#' Fetch the articles reported to OpenAPC
#'
#' Institutions report what they paid for open access to OpenAPC: articles with
#' an article processing charge (`apc_de.csv`, all countries despite its name)
#' and articles under an agreement (`transformative_agreements.csv`). This
#' function downloads both files with the list of institutions and writes the
#' columns needed here to `openapc.csv.gz` in `raw_dir`. [jn_read_openapc()]
#' turns that file into the table `openapc`.
#'
#' Run this by hand before a release, and note the commit in
#' `data-raw/README.md`. OpenAPC is available under the Open Database License
#' (ODbL) 1.0.
#'
#' @param raw_dir Directory where the result is written.
#' @param ref Commit, tag or branch of <https://github.com/OpenAPC/openapc-de>.
#'
#' @return The path to the written file, invisibly.
#' @export
jn_fetch_openapc <- function(raw_dir = "data-raw", ref = "master") {
  url <- paste0("https://raw.githubusercontent.com/OpenAPC/openapc-de/", ref, "/data/")
  read <- function(file) {
    readr::read_csv(
      paste0(url, file),
      col_types = readr::cols(.default = readr::col_character()), progress = FALSE
    )
  }
  out <- combine_openapc(
    apc = read("apc_de.csv"),
    agreements = read("transformative_agreements/transformative_agreements.csv"),
    institutions = read("institutions.csv")
  )
  path <- file.path(raw_dir, "openapc.csv.gz")
  readr::write_csv(out, path, na = "")
  cli::cli_inform("Wrote {nrow(out)} OpenAPC articles to {.file {path}}.")
  invisible(path)
}

# The two OpenAPC files below each other, with ROR ID and country of the institution
combine_openapc <- function(apc, agreements, institutions, call = rlang::caller_env()) {
  unknown <- setdiff(c(apc$institution, agreements$institution), institutions$institution)
  if (length(unknown) > 0) {
    cli::cli_abort("OpenAPC institution{?s} without an entry in {.file institutions.csv}: {.val {unknown}}", call = call)
  }
  if (anyNA(agreements$agreement)) {
    cli::cli_abort("{.file transformative_agreements.csv} has rows without an agreement.", call = call)
  }
  dplyr::bind_rows(agreements, apc) |>
    dplyr::filter(!is.na(.data$doi)) |>
    dplyr::left_join(
      dplyr::select(institutions, "institution", ror = "ror_id", "country"),
      by = "institution"
    ) |>
    dplyr::select(
      "doi", "institution", "ror", "country", "period", "euro", "is_hybrid",
      "agreement", "opt_out"
    ) |>
    dplyr::arrange(is.na(.data$agreement), .data$institution, .data$period, .data$doi)
}

#' Read the articles reported to OpenAPC
#'
#' Turns `openapc.csv.gz`, written by [jn_fetch_openapc()], into the table
#' `openapc`: one row per DOI, with the institution that reported it. The table
#' is too large for the package and comes with [jn_download()].
#'
#' Join it to `agreement_articles` by `doi` to compare articles eligible under an
#' agreement with those an institution has reported. A missing DOI does not mean
#' that an article was not funded: reporting is voluntary, and institutions
#' report with a delay of a year or more.
#'
#' @param raw_dir Directory with the raw file.
#'
#' @return A tibble matching `jn_schema("openapc")`.
#' @source OpenAPC, <https://github.com/OpenAPC/openapc-de>, ODbL 1.0.
#' @export
jn_read_openapc <- function(raw_dir = "data-raw") {
  raw <- readr::read_csv(
    file.path(raw_dir, "openapc.csv.gz"),
    col_types = readr::cols(.default = readr::col_character()), progress = FALSE
  )
  build_openapc(raw)
}

# One row per DOI. `raw` lists agreements first, so an article in both files
# keeps its agreement.
build_openapc <- function(raw) {
  raw |>
    dplyr::transmute(
      doi = tolower(trimws(.data$doi)),
      .data$institution,
      ror = normalize_ror(.data$ror),
      country_code = countrycode::countrycode(.data$country, "iso3c", "iso2c"),
      period = as.integer(.data$period),
      euro = as.integer(round(as.numeric(.data$euro))),
      is_hybrid = as.logical(.data$is_hybrid),
      .data$agreement,
      is_opt_out = as.logical(.data$opt_out)
    ) |>
    dplyr::filter(startsWith(.data$doi, "10.")) |>
    dplyr::distinct(.data$doi, .keep_all = TRUE) |>
    jn_validate("openapc")
}
