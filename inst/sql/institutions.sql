-- institutions: one row per ROR ID that appears as an institution of a first
-- author or as a participant of an agreement, with its name in OpenAlex.
-- The names in the agreement lists differ from list to list, and institutions
-- without an agreement are on none of them.
WITH used AS (
  SELECT DISTINCT LOWER(ror) AS ror
  FROM `{{dataset}}.article_first_authors`
  WHERE ror IS NOT NULL
  UNION DISTINCT
  SELECT DISTINCT LOWER(ror) AS ror
  FROM `{{dataset}}.agreement_institutions`
  WHERE ror IS NOT NULL
),

named AS (
  SELECT
    LOWER(ror) AS ror,
    REGEXP_REPLACE(TRIM(display_name), r'\s+', ' ') AS name,
    ARRAY(
      SELECT DISTINCT other
      FROM UNNEST(ARRAY_CONCAT(
        IFNULL(display_name_acronyms, []),
        IFNULL(display_name_alternatives, [])
      )) AS other
      WHERE other IS NOT NULL AND other != display_name
      ORDER BY other
    ) AS other_names,
    UPPER(country_code) AS country_code,
    type
  FROM `{{openalex}}.institutions`
  WHERE ror IS NOT NULL AND display_name IS NOT NULL
  -- one row, should OpenAlex ever have two records with the same ROR ID
  QUALIFY ROW_NUMBER() OVER (PARTITION BY LOWER(ror) ORDER BY works_count DESC, id) = 1
)

SELECT
  n.ror,
  n.name,
  n.other_names,
  n.country_code,
  n.type
FROM named AS n
INNER JOIN used AS u
  ON u.ror = n.ror
