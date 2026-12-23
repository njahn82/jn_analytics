# Fetch the articles reported to OpenAPC

Institutions report what they paid for open access to OpenAPC: articles
with an article processing charge (`apc_de.csv`, all countries despite
its name) and articles under an agreement
(`transformative_agreements.csv`). This function downloads both files
with the list of institutions and writes the columns needed here to
`openapc.csv.gz` in `raw_dir`.
[`jn_read_openapc()`](https://njahn82.github.io/jn_analytics/reference/jn_read_openapc.md)
turns that file into the table `openapc`.

## Usage

``` r
jn_fetch_openapc(raw_dir = "data-raw", ref = "master")
```

## Arguments

- raw_dir:

  Directory where the result is written.

- ref:

  Commit, tag or branch of <https://github.com/OpenAPC/openapc-de>.

## Value

The path to the written file, invisibly.

## Details

Run this by hand before a release, and note the commit in
`data-raw/README.md`. OpenAPC is available under the Open Database
License (ODbL) 1.0.
