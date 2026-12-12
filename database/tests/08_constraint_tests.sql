/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 08_constraint_tests.sql - show that each constraint type rejects bad data
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 200

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- 1. PRIMARY KEY: duplicate error_type_id (expect ORA-00001 pk_error_types)
INSERT INTO error_types (error_type_id, code, name) VALUES (1, 'TEST', 'Test');

-- 2. FOREIGN KEY: clip in a session that does not exist (expect ORA-02291)
INSERT INTO clips (session_id, sentence_no, clip_code, file_name)
VALUES (9999, 1, 'TTS_99_1', 'TTS 99_1.wav');

-- 3. NOT NULL: user without a full name (expect ORA-01400)
INSERT INTO users (username, full_name, email)
VALUES ('test_user', NULL, 'test_user@klarify.test');

-- 4. UNIQUE: second user with the same username (expect ORA-00001 uq_users_username)
INSERT INTO users (username, full_name, email)
VALUES ('rev01', 'Copy of Reviewer', 'copy_rev01@klarify.test');

-- 5. UNIQUE (function-based index): same e-mail in capitals (expect ORA-00001)
INSERT INTO users (username, full_name, email)
VALUES ('rev01_copy', 'Copy of Reviewer', 'REV01@KLARIFY.TEST');

-- 6. CHECK: clip status that is not in the list (expect ORA-02290 ck_clips_status)
UPDATE clips SET status = 'DONE' WHERE clip_id = 1;

-- 7. CHECK: clip code in the wrong format (expect ORA-02290 ck_clips_clip_code)
UPDATE clips SET clip_code = 'tts-1-1' WHERE clip_id = 1;

-- 8. CHECK (business rule): rejection without a comment (expect ORA-02290 ck_reviews_comment_text)
INSERT INTO reviews (version_id, reviewer_id, decision)
VALUES ((SELECT MIN(version_id) FROM transcript_versions),
        (SELECT user_id FROM users WHERE username = 'admin01'),
        'REJECTED');

-- 9. CHECK (business rule): resolved flag without resolver (expect ORA-02290 ck_flags_resolved_by)
UPDATE flags SET status = 'RESOLVED'
WHERE  flag_id = (SELECT MIN(flag_id) FROM flags WHERE status = 'OPEN');

-- 10. READ ONLY view: change text through the protected view (expect ORA-42399)
UPDATE vw_approved_dataset SET file_name = 'changed.wav'
WHERE  clip_code = (SELECT MIN(clip_code) FROM vw_approved_dataset);

-- 11. DEFAULT: insert a user without role, is_active and created_at
INSERT INTO users (username, full_name, email)
VALUES ('default_test', 'Default Test', 'default_test@klarify.test');

COLUMN username FORMAT A14
COLUMN role     FORMAT A12
COLUMN created  FORMAT A20
SELECT username, role, is_active, TO_CHAR(created_at, 'YYYY-MM-DD HH24:MI') AS created
FROM   users
WHERE  username = 'default_test';

ROLLBACK;

-- Status of all constraints
COLUMN table_name      FORMAT A20
COLUMN constraint_name FORMAT A40
COLUMN type            FORMAT A4
COLUMN status          FORMAT A8
COLUMN validated       FORMAT A13
SELECT table_name, constraint_name, constraint_type AS type, status, validated
FROM   user_constraints
WHERE  constraint_type IN ('P', 'R', 'U', 'C')
ORDER  BY table_name, constraint_type, constraint_name;

-- Summary: every table constraint must be ENABLED and VALIDATED
SELECT constraint_type AS type, status, validated, COUNT(*) AS total
FROM   user_constraints
GROUP  BY constraint_type, status, validated
ORDER  BY constraint_type;

-- System-generated names (expect none)
SELECT COUNT(*) AS sys_named FROM user_constraints WHERE constraint_name LIKE 'SYS_C%';

SHOW CON_NAME
SHOW USER
