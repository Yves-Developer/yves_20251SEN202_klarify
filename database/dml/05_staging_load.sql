/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 05_staging_load.sql - load the raw file into a staging table
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- Folder that holds tts-dataset.csv inside the database server
CREATE OR REPLACE DIRECTORY klarify_raw_dir AS '/opt/oracle/klarify_raw';

-- External table: reads each line of the file as one text value
CREATE TABLE stg_tts_ext (
  raw_line VARCHAR2(4000)
)
ORGANIZATION EXTERNAL (
  TYPE ORACLE_LOADER
  DEFAULT DIRECTORY klarify_raw_dir
  ACCESS PARAMETERS (
    RECORDS DELIMITED BY NEWLINE
    CHARACTERSET AL32UTF8
    BADFILE klarify_raw_dir:'tts_dataset.bad'
    LOGFILE klarify_raw_dir:'tts_dataset.log'
    FIELDS TERMINATED BY X'01'
    MISSING FIELD VALUES ARE NULL
    (raw_line CHAR(4000))
  )
  LOCATION ('tts-dataset.csv')
)
REJECT LIMIT UNLIMITED;

-- Staging table: all data columns are text, so no row can be rejected
CREATE TABLE stg_tts_raw (
  line_no   NUMBER(6),
  raw_line  VARCHAR2(4000)
) TABLESPACE klarify_data;

INSERT INTO stg_tts_raw (line_no, raw_line)
SELECT ROWNUM, raw_line
FROM   stg_tts_ext;

COMMIT;

-- Dataset details from the dataset page and README, also kept as text
CREATE TABLE stg_dataset_info (
  info_key    VARCHAR2(50),
  info_value  VARCHAR2(400)
) TABLESPACE klarify_data;

INSERT INTO stg_dataset_info VALUES ('source_name',       'mbazaNLP Kinyarwanda TTS');
INSERT INTO stg_dataset_info VALUES ('source_url',        'https://huggingface.co/datasets/mbazaNLP/kinyarwanda-tts-dataset');
INSERT INTO stg_dataset_info VALUES ('licence',           'CC BY 4.0');
INSERT INTO stg_dataset_info VALUES ('language_code',     'rw');
INSERT INTO stg_dataset_info VALUES ('creator',           'Digital Umuganda');
INSERT INTO stg_dataset_info VALUES ('recording_note',    'Studio, semi-professional, some reverb');
INSERT INTO stg_dataset_info VALUES ('source_updated_on', '2023-06-27');
INSERT INTO stg_dataset_info VALUES ('collected_on',      '2026-11-25');
INSERT INTO stg_dataset_info VALUES ('speaker',           'voice actress');
INSERT INTO stg_dataset_info VALUES ('speaker_gender',    'female');
COMMIT;

-- Confirm
SELECT COUNT(*) AS lines_in_staging FROM stg_tts_raw;

COLUMN raw_line FORMAT A90
SELECT line_no, raw_line
FROM   stg_tts_raw
WHERE  line_no <= 5
ORDER  BY line_no;

SHOW CON_NAME
SHOW USER
