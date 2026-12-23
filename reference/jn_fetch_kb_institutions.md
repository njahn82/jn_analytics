# Fetch the institution coding of the Kompetenznetzwerk Bibliometrie

Reads the lookup tables of the Kompetenznetzwerk Bibliometrie (KB) for
German institutions from its public BigQuery dataset and writes them to
`kb_institutions.csv` in `raw_dir`.
[`jn_update_reference()`](https://njahn82.github.io/jn_analytics/reference/jn_update_reference.md)
turns this file into
[kb_institutions](https://njahn82.github.io/jn_analytics/reference/kb_institutions.md).
Only the list of institutions is used (ROR ID, sector, university of a
hospital), not the KB's assignment of publications.

## Usage

``` r
jn_fetch_kb_institutions(
  raw_dir = "data-raw",
  kb = "openalex-475813.oal_b_20260626"
)
```

## Arguments

- raw_dir:

  Directory where the result is written.

- kb:

  Fully qualified KB dataset.

## Value

The path to the written file, invisibly.

## Details

The tables have fewer than 5,000 rows each and are read without a query,
so nothing is billed. Run this by hand when the KB publishes a new
dataset, see <https://orion-dbs.community/collections/kb-openbib/>.
