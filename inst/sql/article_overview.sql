-- article_overview: one row per work with everything needed to count and list
-- articles without joins: journal, publisher, access, licence, metadata, and as
-- lists the countries and institutions of the first author and the agreements
-- under which the work is eligible (by first author, as in agreement_articles).
-- `eligible_country_codes`: countries of the matched first-author institutions,
-- as in journal_year_country, not of the consortium.
-- `eligible_through`: agreement and participating institution as one text, so
-- that the pairs stay together in a list.
-- Lists are sorted and empty, never missing.
WITH works AS (
  SELECT
    a.*,
    j.title,
    j.publisher,
    CASE
      WHEN j.oa_model = 'full_oa' AND j.oa_flip_year IS NOT NULL AND a.pub_year <= j.oa_flip_year
        THEN 'hybrid'
      ELSE j.oa_model
    END AS oa_model
  FROM `{{dataset}}.articles` AS a
  LEFT JOIN `{{dataset}}.journals` AS j
    ON j.issn_l = a.issn_l
),

places AS (
  SELECT
    doi,
    ARRAY_AGG(DISTINCT country_code IGNORE NULLS ORDER BY country_code) AS country_codes,
    ARRAY_AGG(DISTINCT ror IGNORE NULLS ORDER BY ror) AS rors
  FROM `{{dataset}}.article_first_authors`
  GROUP BY doi
),

agreements AS (
  SELECT
    doi,
    ARRAY_AGG(DISTINCT agreement_id ORDER BY agreement_id) AS agreement_ids,
    ARRAY_AGG(DISTINCT CONCAT(agreement_id, ' ', ror) ORDER BY CONCAT(agreement_id, ' ', ror)) AS eligible_through
  FROM `{{dataset}}.agreement_articles`
  WHERE author_role = 'first'
  GROUP BY doi
),

eligible AS (
  SELECT
    aa.doi,
    ARRAY_AGG(DISTINCT fa.country_code IGNORE NULLS ORDER BY fa.country_code) AS eligible_country_codes
  FROM `{{dataset}}.article_agreements` AS aa
  INNER JOIN `{{dataset}}.article_first_authors` AS fa
    ON fa.doi = aa.doi
    AND LOWER(fa.ror) = aa.ror_author
  WHERE aa.author_role = 'first' AND aa.match_type IN ('direct', 'child', 'parent')
  GROUP BY aa.doi
)

SELECT
  w.doi,
  w.pub_year,
  w.issn_l,
  w.title,
  w.publisher,
  w.oa_model,
  w.work_type,
  COALESCE(w.oa_model = 'full_oa', FALSE) OR w.is_oa_crossref AS is_oa,
  w.cc_license,
  w.oa_status,
  w.has_orcid,
  w.has_affiliation,
  w.has_funder,
  w.has_abstract,
  IFNULL(p.country_codes, []) AS country_codes,
  IFNULL(p.rors, []) AS rors,
  IFNULL(g.agreement_ids, []) AS agreement_ids,
  IFNULL(e.eligible_country_codes, []) AS eligible_country_codes,
  IFNULL(g.eligible_through, []) AS eligible_through
FROM works AS w
LEFT JOIN places AS p
  ON p.doi = w.doi
LEFT JOIN agreements AS g
  ON g.doi = w.doi
LEFT JOIN eligible AS e
  ON e.doi = w.doi
