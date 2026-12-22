-- journal_year_country: as journal_year, per first-author country.
-- Full counting: a work with first-author affiliations in two countries
-- counts once in each, so take journal totals from journal_year.
-- `articles_oa`: every work in a fully OA journal-year is OA; in a hybrid
-- journal-year, a work is OA with a CC licence in Crossref.
-- `articles_eligible`: works that are eligible under an agreement through a
-- first-author institution in this country. The country is that of the matched
-- institution (ROR ID), not of the consortium: New Zealand's universities take
-- part in agreements of the Australian consortium CAUL.
WITH works AS (
  SELECT
    a.*,
    CASE
      WHEN j.oa_model = 'full_oa' AND j.oa_flip_year IS NOT NULL AND a.pub_year <= j.oa_flip_year
        THEN 'hybrid'
      ELSE j.oa_model
    END AS oa_model
  FROM `{{dataset}}.articles` AS a
  LEFT JOIN `{{dataset}}.journals` AS j
    ON j.issn_l = a.issn_l
),

eligible AS (
  SELECT DISTINCT aa.doi, fa.country_code
  FROM `{{dataset}}.article_agreements` AS aa
  INNER JOIN `{{dataset}}.article_first_authors` AS fa
    ON fa.doi = aa.doi
    AND LOWER(fa.ror) = aa.ror_author
  WHERE aa.author_role = 'first' AND aa.match_type IN ('direct', 'child', 'parent')
)

SELECT
  w.issn_l,
  w.pub_year,
  w.oa_model,
  w.work_type,
  f.country_code,
  COUNT(*) AS articles,
  COUNTIF(w.is_in_crossref) AS articles_in_crossref,
  COUNTIF(w.oa_model = 'full_oa' OR w.is_oa_crossref) AS articles_oa,
  COUNTIF(w.oa_status IN ('diamond', 'gold', 'hybrid')) AS articles_oa_openalex,
  COUNTIF(w.is_oa_crossref) AS articles_with_cc_license,
  COUNTIF(w.has_tdm_link) AS articles_with_tdm_link,
  COUNTIF(w.has_orcid) AS articles_with_orcid,
  COUNTIF(w.has_affiliation) AS articles_with_affiliation,
  COUNTIF(w.has_affiliation_ror) AS articles_with_affiliation_ror,
  COUNTIF(w.has_funder) AS articles_with_funder,
  COUNTIF(w.has_funder_id) AS articles_with_funder_id,
  COUNTIF(w.has_abstract) AS articles_with_abstract,
  COUNTIF(w.has_references) AS articles_with_references,
  COUNTIF(e.doi IS NOT NULL) AS articles_eligible,
  COUNTIF(e.doi IS NOT NULL AND (w.oa_model = 'full_oa' OR w.is_oa_crossref)) AS articles_oa_eligible
FROM works AS w
INNER JOIN (
  SELECT DISTINCT doi, country_code
  FROM `{{dataset}}.article_first_authors`
) AS f
  ON f.doi = w.doi
LEFT JOIN eligible AS e
  ON e.doi = f.doi
  AND e.country_code = f.country_code
GROUP BY w.issn_l, w.pub_year, w.oa_model, w.work_type, f.country_code
