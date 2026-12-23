# Read the articles reported to OpenAPC

Turns `openapc.csv.gz`, written by
[`jn_fetch_openapc()`](https://njahn82.github.io/jn_analytics/reference/jn_fetch_openapc.md),
into the table `openapc`: one row per DOI, with the institution that
reported it. The table is too large for the package and comes with
[`jn_download()`](https://njahn82.github.io/jn_analytics/reference/jn_download.md).

## Usage

``` r
jn_read_openapc(raw_dir = "data-raw")
```

## Source

OpenAPC, <https://github.com/OpenAPC/openapc-de>, ODbL 1.0.

## Arguments

- raw_dir:

  Directory with the raw file.

## Value

A tibble matching `jn_schema("openapc")`.

## Details

Join it to `agreement_articles` by `doi` to compare articles eligible
under an agreement with those an institution has reported. A missing DOI
does not mean that an article was not funded: reporting is voluntary,
and institutions report with a delay of a year or more.
