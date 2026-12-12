/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 05_fn_current_text.sql - lookup: current text of a clip
*/

SET ECHO ON

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- Latest corrected text of the clip, or the original text if it has no version
CREATE OR REPLACE FUNCTION fn_current_text (
  p_clip_id IN clips.clip_id%TYPE
) RETURN transcripts.original_text%TYPE
IS
  v_transcript_id transcripts.transcript_id%TYPE;
  v_text          transcripts.original_text%TYPE;
BEGIN
  SELECT transcript_id, original_text INTO v_transcript_id, v_text
  FROM   transcripts
  WHERE  clip_id = p_clip_id;

  FOR r IN (SELECT corrected_text
            FROM   transcript_versions
            WHERE  transcript_id = v_transcript_id
            ORDER  BY version_no DESC
            FETCH FIRST 1 ROW ONLY) LOOP
    v_text := r.corrected_text;
  END LOOP;

  RETURN v_text;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20012, 'Clip ' || p_clip_id || ' does not exist');
END fn_current_text;
/

SHOW ERRORS FUNCTION fn_current_text
