-- articles: one row per Crossref record in a journal of `journals`.
--
-- Crossref decides which works count, as in hoaddata: a record belongs to a
-- journal if one of its ISSNs does (`journal_issns`), and its year is the
-- year of `issued`. Preprints and repository DOIs carry no journal ISSN and
-- so do not get in, whatever journal OpenAlex names as their source.
-- OpenAlex, joined by DOI, adds the work type and the open access status;
-- without a record there the type is `unknown`. The ISSN-L comes from OpenAlex
-- as well, through `journal_issns`.
-- Works of all types are kept; paratext and other non-research types are
-- filtered downstream on `work_type`.
WITH record_journals AS (
  SELECT DISTINCT
    LOWER(cr.doi) AS doi,
    ji.issn_l
  FROM `{{crossref}}.snapshot` AS cr
  CROSS JOIN UNNEST(cr.issn) AS record_issn
  INNER JOIN `{{dataset}}.journal_issns` AS ji
    ON ji.issn = UPPER(record_issn)
  -- The snapshot is partitioned by year of `issued`, so this also decides
  -- how much is scanned
  WHERE cr.issued >= DATETIME({{year_min}}, 1, 1, 0, 0, 0)
    AND cr.issued < DATETIME({{year_max}} + 1, 1, 1, 0, 0, 0)
),

openalex AS (
  SELECT
    LOWER(REGEXP_REPLACE(w.doi, r'^https?://doi\.org/', '')) AS doi,
    w.id AS openalex_id,
    w.primary_location.source.issn_l AS source_issn_l,
    w.publication_year AS pub_year_openalex,
    w.type AS work_type,
    w.open_access.oa_status AS oa_status
  FROM `{{openalex}}.works` AS w
  -- The OpenAlex year is often one earlier than the Crossref year (online
  -- first), rarely more than two
  WHERE
    w.publication_year BETWEEN {{year_min}} - 2 AND {{year_max}} + 1
    AND w.doi IS NOT NULL
),

-- One row per record. If its ISSNs belong to two journals, or OpenAlex has
-- the DOI twice, the pair in which OpenAlex names the same journal wins
works AS (
  SELECT
    rj.doi,
    rj.issn_l,
    openalex.openalex_id,
    openalex.pub_year_openalex,
    openalex.work_type,
    openalex.oa_status
  FROM record_journals AS rj
  LEFT JOIN openalex
    ON openalex.doi = rj.doi
  QUALIFY ROW_NUMBER() OVER (
    PARTITION BY rj.doi
    ORDER BY
      IF(openalex.source_issn_l = rj.issn_l, 0, 1),
      rj.issn_l,
      openalex.openalex_id
  ) = 1
),

crossref AS (
  SELECT
    LOWER(cr.doi) AS doi,
    EXTRACT(YEAR FROM cr.issued) AS pub_year,
    DATE(cr.issued) AS pub_date,
    cr.license,
    EXISTS (
      SELECT 1 FROM UNNEST(cr.link) AS l
      WHERE l.intended_application = 'text-mining'
    ) AS has_tdm_link,
    cr.abstract IS NOT NULL AS has_abstract,
    -- `reference_count` instead of the `reference` array: Crossref has
    -- distributed all deposited references openly since 2022, for all records,
    -- so both give the same answer, but the array is about 80% of the bytes
    -- scanned
    COALESCE(cr.reference_count, 0) > 0 AS has_references,
    ARRAY_LENGTH(cr.author) AS n_authors,
    (
      SELECT COUNT(1) FROM UNNEST(cr.author) AS a
      WHERE a.orcid IS NOT NULL
    ) AS n_authors_with_orcid,
    -- Affiliations are counted per author: two authors at the same
    -- institution give two affiliations
    (
      SELECT COUNT(1) FROM UNNEST(cr.author) AS a, UNNEST(a.affiliation) AS af
    ) AS n_affiliations,
    (
      SELECT COUNT(1) FROM UNNEST(cr.author) AS a, UNNEST(a.affiliation) AS af
      WHERE EXISTS (
        SELECT 1 FROM UNNEST(af.id) AS i
        WHERE LOWER(i.id_type) = 'ror'
      )
    ) AS n_affiliations_with_ror,
    ARRAY_LENGTH(cr.funder) AS n_funders,
    (
      SELECT COUNT(1) FROM UNNEST(cr.funder) AS f
      WHERE f.doi IS NOT NULL
        OR EXISTS (
          SELECT 1 FROM UNNEST(f.id) AS i
          WHERE LOWER(i.id_type) = 'doi'
        )
    ) AS n_funders_with_id
  FROM `{{crossref}}.snapshot` AS cr
  WHERE cr.issued >= DATETIME({{year_min}}, 1, 1, 0, 0, 0)
    AND cr.issued < DATETIME({{year_max}} + 1, 1, 1, 0, 0, 0)
),

-- CC licence of the version of record, as in hoaddata 0.3. Licences for
-- accepted manuscripts do not count. `delay_in_days` is not used: it is the
-- gap between licence start and publication date, mostly a few days to weeks
-- for regular OA articles, not an embargo. If several licences apply, the
-- most permissive wins.
cc AS (
  SELECT
    doi,
    ARRAY_AGG(cc_license ORDER BY permissiveness LIMIT 1)[OFFSET(0)] AS cc_license
  FROM (
    SELECT
      crossref.doi,
      CASE REGEXP_REPLACE(
        REGEXP_EXTRACT(LOWER(lic.url), r'creativecommons\.org/licenses/(by[a-z-]*)'),
        r'-+$', ''
      )
        WHEN 'by' THEN 'CC BY'
        WHEN 'by-sa' THEN 'CC BY-SA'
        WHEN 'by-nc' THEN 'CC BY-NC'
        WHEN 'by-nc-sa' THEN 'CC BY-NC-SA'
        WHEN 'by-ncsa' THEN 'CC BY-NC-SA'
        WHEN 'by-nd' THEN 'CC BY-ND'
        WHEN 'by-nc-nd' THEN 'CC BY-NC-ND'
        WHEN 'by-ncnd' THEN 'CC BY-NC-ND'
      END AS cc_license
    FROM crossref,
      UNNEST(crossref.license) AS lic
    WHERE COALESCE(lic.content_version, '') != 'am'
  )
  LEFT JOIN UNNEST([
    STRUCT('CC BY' AS lic, 1 AS permissiveness),
    ('CC BY-SA', 2), ('CC BY-NC', 3), ('CC BY-NC-SA', 4),
    ('CC BY-ND', 5), ('CC BY-NC-ND', 6)
  ]) AS ord
    ON ord.lic = cc_license
  WHERE cc_license IS NOT NULL
  GROUP BY doi
)

SELECT
  works.doi,
  works.openalex_id,
  works.issn_l,
  crossref.pub_year,
  crossref.pub_date,
  works.pub_year_openalex,
  COALESCE(works.work_type, 'unknown') AS work_type,
  -- Always TRUE, kept for code that filters on it
  TRUE AS is_in_crossref,
  oa_license.cc_license,
  oa_license.cc_license IS NOT NULL AS is_oa_crossref,
  works.oa_status,
  COALESCE(crossref.has_tdm_link, FALSE) AS has_tdm_link,
  COALESCE(crossref.n_authors_with_orcid, 0) > 0 AS has_orcid,
  COALESCE(crossref.n_affiliations, 0) > 0 AS has_affiliation,
  COALESCE(crossref.n_affiliations_with_ror, 0) > 0 AS has_affiliation_ror,
  COALESCE(crossref.n_funders, 0) > 0 AS has_funder,
  COALESCE(crossref.n_funders_with_id, 0) > 0 AS has_funder_id,
  COALESCE(crossref.has_abstract, FALSE) AS has_abstract,
  COALESCE(crossref.has_references, FALSE) AS has_references,
  COALESCE(crossref.n_authors, 0) AS n_authors,
  COALESCE(crossref.n_authors_with_orcid, 0) AS n_authors_with_orcid,
  COALESCE(crossref.n_affiliations, 0) AS n_affiliations,
  COALESCE(crossref.n_affiliations_with_ror, 0) AS n_affiliations_with_ror,
  COALESCE(crossref.n_funders, 0) AS n_funders,
  COALESCE(crossref.n_funders_with_id, 0) AS n_funders_with_id
FROM works
INNER JOIN crossref
  ON works.doi = crossref.doi
LEFT JOIN cc
  ON works.doi = cc.doi
-- Delayed OA, as in hoaddata 0.3: these journals license their articles
-- CC BY-NC-SA only months after publication, so that licence does not count
CROSS JOIN UNNEST([STRUCT(
  CASE
    WHEN cc.cc_license = 'CC BY-NC-SA'
      AND works.issn_l IN ('0021-9525', '0022-1007', '0022-1295', '0270-6474')
      THEN NULL
    ELSE cc.cc_license
  END AS cc_license
)]) AS oa_license
