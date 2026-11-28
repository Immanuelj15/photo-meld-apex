INSERT INTO pm_config (config_key, config_value, description) VALUES ('START_TURNS', '7', 'Starting turn limit X for round 1');
INSERT INTO pm_config (config_key, config_value, description) VALUES ('STEP_INTERVAL', '3', 'Rounds interval before turn limit decreases');
INSERT INTO pm_config (config_key, config_value, description) VALUES ('STEP_AMOUNT', '1', 'Amount X decreases at each step interval');
INSERT INTO pm_config (config_key, config_value, description) VALUES ('MIN_TURNS', '2', 'Minimum floor for turns per round');
INSERT INTO pm_config (config_key, config_value, description) VALUES ('TURN_TIMER_SEC', '20', 'Seconds allowed per turn capture');
INSERT INTO pm_config (config_key, config_value, description) VALUES ('SIMILARITY_THRESHOLD', '0.75', 'Minimum similarity score (0-1) to converge');
INSERT INTO pm_config (config_key, config_value, description) VALUES ('MAX_CONSEC_FAILS', '3', 'Consecutive failed rounds before game over');
INSERT INTO pm_config (config_key, config_value, description) VALUES ('MAX_CONSEC_DELAYS', '3', 'Consecutive player delays before game over');
INSERT INTO pm_config (config_key, config_value, description) VALUES ('RETENTION_DAYS', '1', 'Days to retain captured photos before purge');

INSERT INTO pm_axes (axis_name, judging_prompt) VALUES ('Colour', 'Compare the dominant and prominent colours of the main subjects in both images. Ignore background lighting differences.');
INSERT INTO pm_axes (axis_name, judging_prompt) VALUES ('Shape', 'Compare the geometric silhouette, outline, and structural form of the primary objects regardless of colour or size.');
INSERT INTO pm_axes (axis_name, judging_prompt) VALUES ('Texture', 'Compare the surface material and tactile feel (e.g., rough, smooth, metallic, wooden, fabric, glossy).');
INSERT INTO pm_axes (axis_name, judging_prompt) VALUES ('Category', 'Judge whether both objects belong to the same functional or semantic category (e.g., stationery, beverage container, electronics).');
INSERT INTO pm_axes (axis_name, judging_prompt) VALUES ('Mood', 'Compare the emotional atmosphere, energy, or vibe conveyed by both scenes (e.g., cozy, chaotic, minimalist, energetic).');