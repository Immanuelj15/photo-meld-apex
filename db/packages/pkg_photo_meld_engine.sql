CREATE OR REPLACE PACKAGE pkg_photo_meld_engine AS
    FUNCTION get_config_num(p_key IN VARCHAR2) RETURN NUMBER;
    FUNCTION calc_turn_limit(p_round_num IN NUMBER) RETURN NUMBER;
    FUNCTION calc_round_score(p_max_turns IN NUMBER, p_turns_used IN NUMBER) RETURN NUMBER;

    PROCEDURE create_game(
        p_player_name   IN  VARCHAR2,
        p_session_token IN  VARCHAR2,
        o_game_id       OUT NUMBER,
        o_room_code     OUT VARCHAR2,
        o_player_id     OUT NUMBER
    );

    PROCEDURE join_game(
        p_room_code     IN  VARCHAR2,
        p_player_name   IN  VARCHAR2,
        p_session_token IN  VARCHAR2,
        o_game_id       OUT NUMBER,
        o_player_id     OUT NUMBER
    );

    PROCEDURE start_next_round(
        p_game_id  IN  NUMBER,
        o_round_id OUT NUMBER,
        o_turn_id  OUT NUMBER
    );

    PROCEDURE evaluate_turn(
        p_turn_id          IN NUMBER,
        p_similarity_score IN NUMBER,
        p_reasoning        IN VARCHAR2
    );

    PROCEDURE cleanup_expired_photos;
END pkg_photo_meld_engine;
/

CREATE OR REPLACE PACKAGE BODY pkg_photo_meld_engine AS

    FUNCTION get_config_num(p_key IN VARCHAR2) RETURN NUMBER IS
        v_val VARCHAR2(200);
    BEGIN
        SELECT config_value INTO v_val FROM pm_config WHERE config_key = p_key;
        RETURN TO_NUMBER(v_val);
    END get_config_num;

    
    FUNCTION calc_turn_limit(p_round_num IN NUMBER) RETURN NUMBER IS
        v_start    NUMBER := get_config_num('START_TURNS');
        v_interval NUMBER := get_config_num('STEP_INTERVAL');
        v_amount   NUMBER := get_config_num('STEP_AMOUNT');
        v_min      NUMBER := get_config_num('MIN_TURNS');
        v_calc     NUMBER;
    BEGIN
        v_calc := v_start - (FLOOR((p_round_num - 1) / v_interval) * v_amount);
        RETURN GREATEST(v_min, v_calc);
    END calc_turn_limit;

    
    FUNCTION calc_round_score(p_max_turns IN NUMBER, p_turns_used IN NUMBER) RETURN NUMBER IS
    BEGIN
        RETURN GREATEST(1, p_max_turns - p_turns_used + 1);
    END calc_round_score;

    
    PROCEDURE create_game(
        p_player_name   IN  VARCHAR2,
        p_session_token IN  VARCHAR2,
        o_game_id       OUT NUMBER,
        o_room_code     OUT VARCHAR2,
        o_player_id     OUT NUMBER
    ) IS
    BEGIN
        o_room_code := DBMS_RANDOM.STRING('U', 6);
        INSERT INTO pm_games (room_code, status)
        VALUES (o_room_code, 'WAITING')
        RETURNING game_id INTO o_game_id;

        INSERT INTO pm_game_players (game_id, player_name, session_token)
        VALUES (o_game_id, p_player_name, p_session_token)
        RETURNING game_player_id INTO o_player_id;
    END create_game;

    
    PROCEDURE join_game(
        p_room_code     IN  VARCHAR2,
        p_player_name   IN  VARCHAR2,
        p_session_token IN  VARCHAR2,
        o_game_id       OUT NUMBER,
        o_player_id     OUT NUMBER
    ) IS
        v_status       VARCHAR2(20);
        v_player_count NUMBER;
        v_round_id     NUMBER;
        v_turn_id      NUMBER;
    BEGIN
        SELECT game_id, status INTO o_game_id, v_status
        FROM pm_games
        WHERE room_code = UPPER(TRIM(p_room_code));

        IF v_status <> 'WAITING' THEN
            RAISE_APPLICATION_ERROR(-20001, 'Game room is already active or finished.');
        END IF;

        INSERT INTO pm_game_players (game_id, player_name, session_token)
        VALUES (o_game_id, p_player_name, p_session_token)
        RETURNING game_player_id INTO o_player_id;

        SELECT COUNT(*) INTO v_player_count FROM pm_game_players WHERE game_id = o_game_id;

        IF v_player_count >= 2 THEN
            UPDATE pm_games SET status = 'ACTIVE' WHERE game_id = o_game_id;
            start_next_round(o_game_id, v_round_id, v_turn_id);
        END IF;
    END join_game;

    
    PROCEDURE start_next_round(
        p_game_id  IN  NUMBER,
        o_round_id OUT NUMBER,
        o_turn_id  OUT NUMBER
    ) IS
        v_next_round NUMBER;
        v_axis_id    NUMBER;
        v_max_turns  NUMBER;
    BEGIN
        SELECT current_round + 1 INTO v_next_round FROM pm_games WHERE game_id = p_game_id;

        SELECT axis_id INTO v_axis_id
        FROM (SELECT axis_id FROM pm_axes WHERE is_active = 'Y' ORDER BY DBMS_RANDOM.VALUE)
        WHERE ROWNUM = 1;

        v_max_turns := calc_turn_limit(v_next_round);

        UPDATE pm_games SET current_round = v_next_round WHERE game_id = p_game_id;

        INSERT INTO pm_rounds (game_id, round_num, axis_id, max_turns_x, turns_used, status)
        VALUES (p_game_id, v_next_round, v_axis_id, v_max_turns, 1, 'ACTIVE')
        RETURNING round_id INTO o_round_id;

        INSERT INTO pm_turns (round_id, turn_num, status)
        VALUES (o_round_id, 1, 'CAPTURING')
        RETURNING turn_id INTO o_turn_id;
    END start_next_round;

    
    PROCEDURE evaluate_turn(
        p_turn_id          IN NUMBER,
        p_similarity_score IN NUMBER,
        p_reasoning        IN VARCHAR2
    ) IS
        v_round_id      NUMBER;
        v_game_id       NUMBER;
        v_turn_num      NUMBER;
        v_max_turns     NUMBER;
        v_threshold     NUMBER := get_config_num('SIMILARITY_THRESHOLD');
        v_max_fails     NUMBER := get_config_num('MAX_CONSEC_FAILS');
        v_max_delays    NUMBER := get_config_num('MAX_CONSEC_DELAYS');
        v_has_delay     NUMBER := 0;
        v_delay_gameover NUMBER := 0;
        v_converged     CHAR(1) := 'N';
        v_points        NUMBER := 0;
        v_consec_fails  NUMBER;
        v_next_round_id NUMBER;
        v_next_turn_id  NUMBER;
    BEGIN
        SELECT t.round_id, t.turn_num, r.game_id, r.max_turns_x
        INTO v_round_id, v_turn_num, v_game_id, v_max_turns
        FROM pm_turns t
        JOIN pm_rounds r ON r.round_id = t.round_id
        WHERE t.turn_id = p_turn_id;

        
        FOR p IN (SELECT game_player_id FROM pm_game_players WHERE game_id = v_game_id) LOOP
            DECLARE
                v_is_delay CHAR(1) := 'Y';
            BEGIN
                SELECT NVL(MAX(is_delay), 'Y') INTO v_is_delay
                FROM pm_submissions
                WHERE turn_id = p_turn_id AND game_player_id = p.game_player_id;

                IF v_is_delay = 'Y' THEN
                    v_has_delay := 1;
                    UPDATE pm_game_players
                    SET consec_delays = consec_delays + 1
                    WHERE game_player_id = p.game_player_id;
                ELSE
                    UPDATE pm_game_players
                    SET consec_delays = 0
                    WHERE game_player_id = p.game_player_id;
                END IF;
            END;
        END LOOP;

        
        SELECT COUNT(*) INTO v_delay_gameover
        FROM pm_game_players
        WHERE game_id = v_game_id AND consec_delays >= v_max_delays;

        
        IF v_has_delay = 0 AND NVL(p_similarity_score, 0) >= v_threshold THEN
            v_converged := 'Y';
        END IF;

        UPDATE pm_turns
        SET status           = 'REVEALED',
            similarity_score = p_similarity_score,
            is_converged     = v_converged,
            judge_reasoning  = p_reasoning
        WHERE turn_id = p_turn_id;

       
        IF v_delay_gameover > 0 THEN
            UPDATE pm_rounds SET status = 'FAILED', ended_at = SYSTIMESTAMP WHERE round_id = v_round_id;
            UPDATE pm_games
            SET status = 'FINISHED',
                game_over_reason = 'Three consecutive delays by a player',
                ended_at = SYSTIMESTAMP
            WHERE game_id = v_game_id;
            RETURN;
        END IF;

        
        IF v_converged = 'Y' THEN
            v_points := calc_round_score(v_max_turns, v_turn_num);

            UPDATE pm_rounds
            SET status = 'WON', points_earned = v_points, ended_at = SYSTIMESTAMP
            WHERE round_id = v_round_id;

            UPDATE pm_games
            SET total_score = total_score + v_points,
                consec_failed_rounds = 0
            WHERE game_id = v_game_id;

            start_next_round(v_game_id, v_next_round_id, v_next_turn_id);

        ELSIF v_turn_num < v_max_turns THEN
            UPDATE pm_rounds SET turns_used = v_turn_num + 1 WHERE round_id = v_round_id;

            INSERT INTO pm_turns (round_id, turn_num, status)
            VALUES (v_round_id, v_turn_num + 1, 'CAPTURING');

        ELSE
            
            UPDATE pm_rounds SET status = 'FAILED', ended_at = SYSTIMESTAMP WHERE round_id = v_round_id;

            UPDATE pm_games
            SET consec_failed_rounds = consec_failed_rounds + 1
            WHERE game_id = v_game_id
            RETURNING consec_failed_rounds INTO v_consec_fails;

            IF v_consec_fails >= v_max_fails THEN
                UPDATE pm_games
                SET status = 'FINISHED',
                    game_over_reason = 'Three consecutive failed rounds',
                    ended_at = SYSTIMESTAMP
                WHERE game_id = v_game_id;
            ELSE
                start_next_round(v_game_id, v_next_round_id, v_next_turn_id);
            END IF;
        END IF;
    END evaluate_turn;

    
    PROCEDURE cleanup_expired_photos IS
        v_days NUMBER := get_config_num('RETENTION_DAYS');
    BEGIN
        UPDATE pm_submissions
        SET photo_blob = NULL
        WHERE photo_blob IS NOT NULL
          AND submitted_at < SYSTIMESTAMP - NUMTODSINTERVAL(v_days, 'DAY');
    END cleanup_expired_photos;

END pkg_photo_meld_engine;
/