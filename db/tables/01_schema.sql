CREATE TABLE pm_config (
    config_key    VARCHAR2(50) PRIMARY KEY,
    config_value  VARCHAR2(200) NOT NULL,
    description   VARCHAR2(500),
    updated_at    TIMESTAMP DEFAULT SYSTIMESTAMP
);

CREATE TABLE pm_axes (
    axis_id        NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    axis_name      VARCHAR2(100) NOT NULL UNIQUE,
    judging_prompt VARCHAR2(1000) NOT NULL,
    is_active      CHAR(1) DEFAULT 'Y' CHECK (is_active IN ('Y', 'N')),
    created_at     TIMESTAMP DEFAULT SYSTIMESTAMP
);

CREATE TABLE pm_games (
    game_id              NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    room_code            VARCHAR2(10) NOT NULL UNIQUE,
    status               VARCHAR2(20) DEFAULT 'WAITING' CHECK (status IN ('WAITING', 'ACTIVE', 'FINISHED')),
    current_round        NUMBER DEFAULT 0,
    consec_failed_rounds NUMBER DEFAULT 0,
    total_score          NUMBER DEFAULT 0,
    game_over_reason     VARCHAR2(200),
    created_at           TIMESTAMP DEFAULT SYSTIMESTAMP,
    ended_at             TIMESTAMP
);

CREATE TABLE pm_game_players (
    game_player_id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    game_id        NUMBER NOT NULL REFERENCES pm_games(game_id) ON DELETE CASCADE,
    player_name    VARCHAR2(100) NOT NULL,
    session_token  VARCHAR2(128) NOT NULL,
    consec_delays  NUMBER DEFAULT 0,
    joined_at      TIMESTAMP DEFAULT SYSTIMESTAMP,
    CONSTRAINT uq_game_player_name UNIQUE (game_id, player_name)
);

CREATE TABLE pm_rounds (
    round_id      NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    game_id       NUMBER NOT NULL REFERENCES pm_games(game_id) ON DELETE CASCADE,
    round_num     NUMBER NOT NULL,
    axis_id       NUMBER NOT NULL REFERENCES pm_axes(axis_id),
    max_turns_x   NUMBER NOT NULL,
    turns_used    NUMBER DEFAULT 0,
    status        VARCHAR2(20) DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'WON', 'FAILED')),
    points_earned NUMBER DEFAULT 0,
    started_at    TIMESTAMP DEFAULT SYSTIMESTAMP,
    ended_at      TIMESTAMP
);

CREATE TABLE pm_turns (
    turn_id          NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    round_id         NUMBER NOT NULL REFERENCES pm_rounds(round_id) ON DELETE CASCADE,
    turn_num         NUMBER NOT NULL,
    status           VARCHAR2(20) DEFAULT 'CAPTURING' CHECK (status IN ('CAPTURING', 'JUDGING', 'REVEALED')),
    started_at       TIMESTAMP DEFAULT SYSTIMESTAMP,
    similarity_score NUMBER(5,4),
    is_converged     CHAR(1) DEFAULT 'N' CHECK (is_converged IN ('Y', 'N')),
    judge_reasoning  VARCHAR2(1000)
);

CREATE TABLE pm_submissions (
    submission_id   NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    turn_id         NUMBER NOT NULL REFERENCES pm_turns(turn_id) ON DELETE CASCADE,
    game_player_id  NUMBER NOT NULL REFERENCES pm_game_players(game_player_id) ON DELETE CASCADE,
    photo_blob      BLOB,
    mime_type       VARCHAR2(50),
    file_size_bytes NUMBER,
    image_hash      VARCHAR2(128),
    submitted_at    TIMESTAMP DEFAULT SYSTIMESTAMP,
    is_delay        CHAR(1) DEFAULT 'N' CHECK (is_delay IN ('Y', 'N')),
    CONSTRAINT uq_turn_player UNIQUE (turn_id, game_player_id)
);