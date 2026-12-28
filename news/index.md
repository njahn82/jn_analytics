# Changelog

## jnanalytics 0.1.0.9000

First version. jnanalytics succeeds hoaddata 0.3: it covers all journals
in transformative agreements, hybrid and fully open access, and
implements the data model in `draft_implementation.md`. hoaddata 0.3
stays available unchanged for code that relies on its tables.

- Journal titles have their apostrophe back where OpenAlex drops it, for
  example “Alzheimer’s & Dementia” and “Annales d’Endocrinologie”.

- Nine agreements had participants with a wrong or no ROR ID in the JCT
  lists, among them the University of the Basque Country, Rome Tor
  Vergata and Brescia at Elsevier. 12 ROR IDs are added and 12 removed.
  About 675 articles from 2025 will be matched to their agreement with
  the next build.

- PNAS (National Academy of Sciences) and its four agreements are left
  out, through `data-raw/manual/exclusions.csv`. Its articles leave the
  article tables with the next build.

- Crossref now decides which works are in `articles`, as in hoaddata: a
  record counts if one of its ISSNs belongs to a journal, in the year of
  `issued`. Before, OpenAlex named the journal, and repository copies
  (e.g. of RWTH Aachen, Jülich, Bayreuth) counted as subscription
  articles in hybrid journals. OpenAlex adds affiliations, work types
  and the open access status. `pub_year_openalex` replaces
  `pub_year_crossref`, records without an OpenAlex work have the
  `work_type` `unknown`, and `is_in_crossref` is always `TRUE`.

- Journals from the hoaddata lists go through the ISSN map, as OpenAlex
  has given 585 of them another ISSN-L since. 570 were in `journals`
  twice, and 581 had no `oa_model`. Every journal has one now.

- The export tries again if a download from BigQuery fails or is
  incomplete, and the build workflow keeps its state after an error, so
  that the next run does not build the finished tables again.

- `journal_year` and `journal_year_country` count the works eligible
  under an agreement by first author (`articles_eligible`,
  `articles_oa_eligible`). By country, the matched institution decides,
  not the consortium: articles from New Zealand count there, although
  the Australian consortium CAUL negotiates.

- New reference table `kb_institutions`: German institutions and their
  sectors as coded by the Kompetenznetzwerk Bibliometrie (KB), by ROR
  ID. University hospitals count with their university, Max Planck and
  Fraunhofer institutes with their society; `kb_unit` keeps the hospital
  or institute.
  [`jn_fetch_kb_institutions()`](https://njahn82.github.io/jn_analytics/reference/jn_fetch_kb_institutions.md)
  updates the source file.

- New table `article_overview`: one row per work with its journal,
  publisher, access and licence, and as lists the countries and
  institutions of the first author and the agreements that cover it. It
  serves the data viewer of the dashboard, where every number leads to
  its articles.

- New table `institutions`: one name per ROR ID, with other names,
  country and type from OpenAlex, for all institutions of first authors
  and all participants of agreements. Names were only in
  `agreement_institutions` before, where they differ between lists and
  most institutions are missing.

- New table `openapc`: the articles that institutions reported to
  OpenAPC, with an article processing charge or under an agreement, by
  DOI. Compare it with `agreement_articles` to see how many eligible
  articles are on record there. The table is under the ODbL.
  [`jn_fetch_openapc()`](https://njahn82.github.io/jn_analytics/reference/jn_fetch_openapc.md)
  updates the source file.

- Agreement dates, countries and lead institutions come from the OA
  Forward Registry of December 2026, which succeeds the ESAC registry:
  113 agreements have another period, and only 2 periods are still
  inferred (149 before).

- Corrected participants: the Max Planck Society in eight agreements,
  Federation University Australia in eight and Forschungszentrum Jülich
  in `sage2026gac` were listed under ROR IDs without articles. The
  mistyped agreement `kar52025bibsam` is excluded, and the build stops
  at agreement IDs with a year outside 2010 to 2035.

- The build runs as a `targets` pipeline (`_targets.R`): only steps
  whose inputs changed rerun (raw files, SQL templates,
  Crossref/OpenAlex snapshots, calendar year). GitHub Actions runs it on
  demand (`build.yaml`) and checks the package on every push
  (`check.yaml`). New helpers
  [`jn_bq_auth()`](https://njahn82.github.io/jn_analytics/reference/jn_bq_auth.md),
  [`jn_snapshots()`](https://njahn82.github.io/jn_analytics/reference/jn_snapshots.md)
  and
  [`jn_save_reference()`](https://njahn82.github.io/jn_analytics/reference/jn_save_reference.md).

- Agreement coverage: new reference table `agreement_institutions` (JCT
  institutions with ROR IDs), article-level `article_agreements` in
  BigQuery (matches by corresponding or first author, direct, child,
  parent or related institution per OpenAlex, with the Crossref
  publication date (`articles.pub_date`) within the agreement period)
  and the aggregate `agreement_journal_year` (direct, child and parent
  matches; related ones are kept for comparison only). Agreements
  missing from ESAC get an inferred period
  (`agreements.is_period_inferred`).

- pkgdown website with a README home page and a “Data model” article
  that documents every table, column and counting rule from the schema;
  deployed to GitHub Pages by `pkgdown.yaml`.

- New
  [`jn_download()`](https://njahn82.github.io/jn_analytics/reference/jn_download.md)
  fetches a release from Hugging Face into a folder (`my_data` by
  default), updates it when a new release is out or keeps it frozen at
  one release, and returns it as a source for the analysis functions. By
  default it leaves out the large article tables.
  [`jn_source()`](https://njahn82.github.io/jn_analytics/reference/jn_source.md)
  says once per session when a downloaded folder is behind the latest
  release (`options(jnanalytics.check_updates = FALSE)` turns it off).

- All tables, including the article tables, are published as Parquet
  files in the Hugging Face dataset `najkoja/jn_analytics`, one tagged
  commit per release (named after the build date), with a generated
  dataset card. New
  [`jn_upload_hf()`](https://njahn82.github.io/jn_analytics/reference/jn_upload_hf.md);
  the pipeline exports and uploads after each build. The Parquet files
  are no longer committed to `parquet/` of the repository. The website’s
  “Download the data” page links to Hugging Face.

- [`jn_publish()`](https://njahn82.github.io/jn_analytics/reference/jn_publish.md)
  exports all tables (see
  [`jn_publish_tables()`](https://njahn82.github.io/jn_analytics/reference/jn_publish_tables.md));
  the article tables are written as one file per publication year
  (`articles/articles_2025.parquet`, …).

- The article tables are partitioned by `pub_year` in BigQuery, so
  queries and exports for single years scan less.
  `article_first_authors` and `article_agreements` have a new `pub_year`
  column.

- [`jn_source()`](https://njahn82.github.io/jn_analytics/reference/jn_source.md)
  reads tables stored as a folder of files, so the article tables can be
  analysed from a download as well as from BigQuery.

- Two new tables for drill-downs by institution, for example in the
  dashboard: `agreement_articles` lists every eligible work per
  agreement, institution and author role with its journal, type and OA
  status (no joins needed), and `agreement_institution_year` sums it per
  institution, year, OA model and work type. A work is attributed to the
  participating institutions it matches directly or through a child, and
  only otherwise, once, to the umbrella organisation through which it is
  eligible (`match_type`). `agreement_articles` is clustered by
  agreement and institution in BigQuery and sorted that way in its
  yearly Parquet files, so a query for one agreement reads little data.

- Agreement coverage counts a `parent` match only if the agreement lists
  at least two institutions whose only parent it is (an umbrella
  organisation such as CSIC or the Chinese Academy of Sciences).
  Otherwise the match is stored as `parent_single` and not counted:
  OpenAlex lists the shareholders of European XFEL (CNRS, INFN, CEA and
  others) as its parents, and Spanish universities as parents of joint
  institutes with CSIC, which made their authors eligible under
  agreements that do not cover them. In 2025 this removes about 24,000
  of 25,500 work-agreement pairs counted only through a parent.

- Curated corrections of the JCT institution lists in
  `data-raw/manual/institution_corrections.csv` add or remove
  participating institutions per agreement, with their source. The first
  fixes `ieee2025cas` (IEEE and DRAA) against IEEE’s partner list: six
  universities added, among them South China University of Technology,
  and fourteen removed. A correction that no longer applies stops the
  build.

- [`normalize_ror()`](https://njahn82.github.io/jn_analytics/reference/normalize_ror.md)
  brings ROR IDs into one canonical form.

- A CC licence counts for the version of record whatever its start date
  in Crossref (`delay_in_days` is ignored), as in hoaddata 0.3.

- Every work in a fully OA journal-year counts as OA (`articles_oa`); in
  hybrid journal-years, OA means a CC licence in Crossref. The licence
  evidence alone is the new `articles_with_cc_license` in
  `journal_year`, `journal_year_country` and `agreement_journal_year`,
  reported by
  [`jn_metadata()`](https://njahn82.github.io/jn_analytics/reference/jn_oa.md)
  as `share_cc_license`.

- All journal-year aggregates carry a year-aware `oa_model`: a journal
  counts as hybrid up to and including its OpenAlex `oa_flip_year` (a
  transition year) and as fully OA afterwards.

- Publisher-wide flips to open access are curated in
  `data-raw/manual/oa_flips.csv`. ACM journals count as fully OA from
  2026.

- [`jn_oa()`](https://njahn82.github.io/jn_analytics/reference/jn_oa.md),
  [`jn_licenses()`](https://njahn82.github.io/jn_analytics/reference/jn_oa.md)
  and
  [`jn_metadata()`](https://njahn82.github.io/jn_analytics/reference/jn_oa.md)
  give journal-level statistics per agreement: `by = "agreement_id"` and
  `agreement = <ESAC IDs>` cover all works in an agreement’s journals,
  by default only in the years the agreement ran (`agreement_period`).

- The analysis functions cover all journals by default; split hybrid
  from fully OA journals with `by = "oa_model"` or filter with
  `oa_model`.

- The Journal Checker Tool is the only source of journals and
  agreements. German Open Access Monitor (OAM) agreements are no longer
  included.

- `journals` gains `oa_model` to tell hybrid from fully open access
  journals. Journals that hoaddata 0.3 dropped as fully OA are now kept
  and flagged.

- Dashboard pages (`portfolios`) move from hoaddash `config.csv` into
  the data, one row per page and agreement, so each page lists its ESAC
  IDs; its journals follow from `agreement_journals`.

- Journals get ISSN-Ls, titles, OpenAlex IDs and their OA model
  (`hybrid` or `full_oa`, plus `oa_flip_year`) from OpenAlex.

- Article and aggregate tables count works by OpenAlex `work_type`, so
  all works and research articles (`article`, `review`) come from the
  same tables.

- [`jn_bq_config()`](https://njahn82.github.io/jn_analytics/reference/jn_bq_config.md)
  and
  [`jn_sql()`](https://njahn82.github.io/jn_analytics/reference/jn_sql.md)
  define and render the BigQuery build; inputs are the OpenAlex
  (`openalex_walden`) and Crossref (`cr_instant`) snapshots, output goes
  to `subugoe-collaborative.jn_analytics`.

- [`jn_oa()`](https://njahn82.github.io/jn_analytics/reference/jn_oa.md),
  [`jn_licenses()`](https://njahn82.github.io/jn_analytics/reference/jn_oa.md)
  and
  [`jn_metadata()`](https://njahn82.github.io/jn_analytics/reference/jn_oa.md)
  compute OA shares, licence mix and metadata coverage for all journals
  or a portfolio, globally or by first-author country. They run
  unchanged on the Parquet export and on BigQuery via
  [`jn_source()`](https://njahn82.github.io/jn_analytics/reference/jn_source.md);
  [`jn_tbl()`](https://njahn82.github.io/jn_analytics/reference/jn_source.md)
  gives direct access to any table, including article-level data in
  BigQuery.

- [`jn_build()`](https://njahn82.github.io/jn_analytics/reference/jn_build.md)
  builds all BigQuery tables in order: `articles`,
  `article_first_authors`, `journal_year`, `journal_year_country`,
  `journal_year_license` and `journal_year_country_license`. Country
  tables cover every first-author country (full counting) instead of a
  fixed Germany scope.

- [`jn_publish()`](https://njahn82.github.io/jn_analytics/reference/jn_publish.md)
  exports the reference tables and journal-level aggregates as
  zstd-compressed Parquet with column descriptions in the file metadata,
  plus a `release` table
  ([`jn_release()`](https://njahn82.github.io/jn_analytics/reference/jn_release.md))
  with version and snapshot dates.

- [`jn_build_table()`](https://njahn82.github.io/jn_analytics/reference/jn_build_table.md)
  builds a table in BigQuery from an `inst/sql` template and sets column
  descriptions from the schema;
  [`jn_upload_reference()`](https://njahn82.github.io/jn_analytics/reference/jn_upload_reference.md)
  uploads the reference tables. `articles` is the first table built this
  way.

- [`jn_fetch_openalex_sources()`](https://njahn82.github.io/jn_analytics/reference/jn_fetch_openalex_sources.md)
  downloads OpenAlex journal metadata for the JCT journals.

- [`jn_schema()`](https://njahn82.github.io/jn_analytics/reference/jn_schema.md),
  [`jn_tables()`](https://njahn82.github.io/jn_analytics/reference/jn_tables.md)
  and
  [`jn_validate()`](https://njahn82.github.io/jn_analytics/reference/jn_validate.md)
  expose and enforce one schema for column names, types and descriptions
  (`inst/schema/columns.csv`). Package docs are generated from it.

- [`jn_update_reference()`](https://njahn82.github.io/jn_analytics/reference/jn_update_reference.md)
  builds the reference tables `journals`, `journal_issns`, `agreements`,
  `agreement_journals` and `portfolios`.
