-- Denormalize preview_dna onto threads table and resync current_generation with active specimens
ALTER TABLE threads ADD COLUMN preview_dna TEXT;

-- Sync current_generation to the latest active generation in specimens
UPDATE threads
SET current_generation = COALESCE(
  (
    SELECT s.generation
    FROM specimens s
    WHERE s.thread_id = threads.id
      AND s.status = 'active'
      AND s.is_honeypot = 0
    ORDER BY s.generation DESC
    LIMIT 1
  ),
  current_generation
);

-- Backfill preview_dna using the representative/top-liked specimen from the latest active generation
UPDATE threads
SET preview_dna = (
  SELECT s.dna
  FROM specimens s
  WHERE s.thread_id = threads.id
    AND s.generation = (
      SELECT s2.generation
      FROM specimens s2
      WHERE s2.thread_id = threads.id
        AND s2.status = 'active'
        AND s2.is_honeypot = 0
      ORDER BY s2.generation DESC
      LIMIT 1
    )
    AND s.status = 'active'
    AND s.is_honeypot = 0
  ORDER BY s.is_representative DESC, s.likes_count DESC
  LIMIT 1
);

