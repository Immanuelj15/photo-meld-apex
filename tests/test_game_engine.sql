DECLARE
    v_game_id   NUMBER;
    v_room_code VARCHAR2(10);
    v_p1_id     NUMBER;
    v_p2_id     NUMBER;
    v_turn_id   NUMBER;
    v_score     NUMBER;
    v_status    VARCHAR2(20);
BEGIN
    -- Test 1: Step-down calculation
    IF pkg_photo_meld_engine.calc_turn_limit(1) <> 7
       OR pkg_photo_meld_engine.calc_turn_limit(4) <> 6
       OR pkg_photo_meld_engine.calc_turn_limit(16) <> 2 THEN
        RAISE_APPLICATION_ERROR(-20101, 'Step-down turn limit test failed');
    END IF;

    -- Test 2: Scoring formula
    IF pkg_photo_meld_engine.calc_round_score(7, 1) <> 7
       OR pkg_photo_meld_engine.calc_round_score(7, 7) <> 1 THEN
        RAISE_APPLICATION_ERROR(-20102, 'Scoring formula test failed');
    END IF;

    -- Test 3: Game creation, join & round win
    pkg_photo_meld_engine.create_game('Alice', 'tok_p1', v_game_id, v_room_code, v_p1_id);
    pkg_photo_meld_engine.join_game(v_room_code, 'Bob', 'tok_p2', v_game_id, v_p2_id);

    SELECT t.turn_id INTO v_turn_id
    FROM pm_turns t JOIN pm_rounds r ON r.round_id = t.round_id
    WHERE r.game_id = v_game_id AND r.round_num = 1;

    INSERT INTO pm_submissions (turn_id, game_player_id, mime_type, file_size_bytes, image_hash, is_delay)
    VALUES (v_turn_id, v_p1_id, 'image/jpeg', 45000, 'hash_a1', 'N');
    INSERT INTO pm_submissions (turn_id, game_player_id, mime_type, file_size_bytes, image_hash, is_delay)
    VALUES (v_turn_id, v_p2_id, 'image/jpeg', 48000, 'hash_b1', 'N');

    pkg_photo_meld_engine.evaluate_turn(v_turn_id, 0.88, 'Matched colour');

    SELECT total_score, status INTO v_score, v_status FROM pm_games WHERE game_id = v_game_id;
    IF v_score <> 7 OR v_status <> 'ACTIVE' THEN
        RAISE_APPLICATION_ERROR(-20103, 'Round win scoring assertion failed');
    END IF;

    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('ALL UNIT TESTS PASSED SUCCESSFULLY.');
END;