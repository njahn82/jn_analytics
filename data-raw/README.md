# data-raw

Inputs for the bundled reference tables. Rebuild them from the package root with

```r
source("data-raw/reference.R")
```

| File | Content | Source |
| --- | --- | --- |
| `jct_jn_all.csv.gz` | Journal lists per agreement, with the last time each row was seen | JCT scraper <https://github.com/njahn82/jct_data> (`data/jct_jn_all.csv`), copied here by hand and gzipped (`gzip -9 jct_jn_all.csv`; 82 MB → 12 MB) |
| `jct_inst_all.csv` | Institutions (with ROR IDs) per agreement, with the last time each row was seen | JCT scraper (`data/`), copied here by hand |
| `esac_df.csv` | Agreement metadata: publisher, countries, lead organisation, dates | OA Forward Registry (formerly ESAC registry), read by `combine.R` of the JCT scraper (`data/`), copied here by hand |
| `legacy/jct_hybrid_jns.csv.gz` | Agreement–ISSN links used by hoaddata 0.3 (JCT snapshots 2021–2026) | hoaddata 0.3.11 |
| `legacy/jct_institutions.csv` | Agreement institutions used by hoaddata 0.3 | hoaddata 0.3.11 |
| `legacy/journal_titles.csv` | Fallback journal titles (`jct_oalex_venues`) | hoaddata 0.3.11 |
| `openalex_sources.csv` | OpenAlex journals sharing an ISSN with the JCT lists: ISSNs, ISSN-L, title, `is_oa`, `is_in_doaj`, `oa_flip_year`. Primary source for ISSN-Ls and `oa_model` | `jn_fetch_openalex_sources()`, `openalex_walden.sources` |
| `kb_institutions.csv` | German institutions as coded by the Kompetenznetzwerk Bibliometrie: ROR ID, sectors, university of a hospital. CC0 | `jn_fetch_kb_institutions()`, KB dataset `oal_b_20260626` |
| `openapc.csv.gz` | Articles that institutions reported to OpenAPC, with or without an agreement: DOI, institution, ROR ID, year, amount. ODbL 1.0 | `jn_fetch_openapc()`, commit `992a0733` of <https://github.com/OpenAPC/openapc-de> (18 December 2026) |
| `manual/kb_institutions.csv` | ROR IDs the KB lacks or lists without their university, with the KB ID to count them with, the name of the hospital or institute (`unit`) and a reason. The build stops once the KB has them | curated |
| `manual/exclusions.csv` | Agreements to drop, with a reason | curated |
| `manual/oa_model.csv` | Journals with a known OA model (`hybrid` or `full_oa`), with a reason. Overrides any automatic classification | curated |
| `manual/oa_flips.csv` | Publishers that turned all their journals fully OA, with the first fully OA year (`full_oa_from`) and a source. Their hybrid and unclassified journals become `full_oa` with `oa_flip_year = full_oa_from - 1` | curated |
| `manual/publisher_names.csv` | Publisher name variants → normalised name | curated |
| `manual/agreement_publishers.csv` | Publisher for ESAC ID prefixes missing from `esac_df.csv` | curated |
| `manual/institution_corrections.csv` | Participating institutions to `add` to or `remove` from an agreement where the JCT list is wrong, with ROR ID, name and source (`reason`). The build stops if a correction no longer applies | curated |
| `manual/portfolios.csv` | Dashboard publisher pages (replaces the JCT part of hoaddash `config.csv`) | curated |
| `diagnostics/unmatched_jct.csv` | Output: JCT rows that could not be matched to an ISSN-L | generated |
| `diagnostics/institutions_without_ror.csv` | Output: JCT institutions without a valid ROR ID, not matchable | generated |
