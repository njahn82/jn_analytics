# German institutions as coded by the Kompetenznetzwerk Bibliometrie

Which institution and sector the Kompetenznetzwerk Bibliometrie (KB)
assigns to a ROR ID. University hospitals count with their university,
and the institutes of Max Planck and Fraunhofer with their society;
`kb_unit` keeps the hospital or institute. Use it to group articles by
first-author ROR ID; the match of articles to agreements does not depend
on it. A few ROR IDs missing from the KB are added in
`data-raw/manual/kb_institutions.csv`.

## Usage

``` r
kb_institutions
```

## Format

A tibble with 8 columns:

- `ror` (string, key): ROR ID, full URL

- `kb_id` (string): KB ID of the institution it counts for; for a
  university hospital the ID of the university

- `kb_name` (string): Name of that institution in the KB, one per
  institution

- `kb_sectors` (string): KB sector codes, several joined with `|`, e.g.
  `uni`, `fh`, `mpg`, `hgf|uni`; `NA` = no current sector. The codes are
  listed in the data model article

- `is_university_hospital` (boolean): University hospital, counted with
  its university as in the KB

- `kb_group_id` (string): KB ID of the top level: the Max Planck Society
  or the Fraunhofer-Gesellschaft for their institutes, otherwise `kb_id`

- `kb_group` (string): Name of the top level in the KB, e.g. the
  university together with its hospital

- `kb_unit` (string): University hospital or institute the ROR ID stands
  for within `kb_group`; `NA` = the ROR ID is that of the group itself

## Source

Kompetenznetzwerk Bibliometrie, dataset `oal_b_20260626`
(<https://orion-dbs.community/collections/kb-openbib/>). The KB
publishes the coding under CC0 in OPENBIB
(<https://zenodo.org/records/18429476>).

## See also

Other reference tables:
[`agreement_institutions`](https://njahn82.github.io/jn_analytics/reference/agreement_institutions.md),
[`agreement_journals`](https://njahn82.github.io/jn_analytics/reference/agreement_journals.md),
[`agreements`](https://njahn82.github.io/jn_analytics/reference/agreements.md),
[`journal_issns`](https://njahn82.github.io/jn_analytics/reference/journal_issns.md),
[`journals`](https://njahn82.github.io/jn_analytics/reference/journals.md),
[`portfolios`](https://njahn82.github.io/jn_analytics/reference/portfolios.md)
