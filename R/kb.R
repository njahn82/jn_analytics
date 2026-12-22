#' Fetch the institution coding of the Kompetenznetzwerk Bibliometrie
#'
#' Reads the lookup tables of the Kompetenznetzwerk Bibliometrie (KB) for German
#' institutions from its public BigQuery dataset and writes them to
#' `kb_institutions.csv` in `raw_dir`. [jn_update_reference()] turns this file
#' into [kb_institutions]. Only the list of institutions is used (ROR ID,
#' sector, university of a hospital), not the KB's assignment of publications.
#'
#' The tables have fewer than 5,000 rows each and are read without a query, so
#' nothing is billed. Run this by hand when the KB publishes a new dataset, see
#' <https://orion-dbs.community/collections/kb-openbib/>.
#'
#' @param raw_dir Directory where the result is written.
#' @param kb Fully qualified KB dataset.
#'
#' @return The path to the written file, invisibly.
#' @export
jn_fetch_kb_institutions <- function(raw_dir = "data-raw",
                                     kb = "openalex-475813.oal_b_20260626") {
  rlang::check_installed("bigrquery")
  kb <- strsplit(kb, ".", fixed = TRUE)[[1]]
  read <- function(table) {
    bigrquery::bq_table_download(bigrquery::bq_table(kb[1], kb[2], table), quiet = TRUE)
  }
  out <- dplyr::bind_rows(
    institution = kb_lookup(
      read("add_institution_lookup_kb"), read("add_institution_lookup_kb_suppl")
    ),
    # Faculties, university hospitals and other parts of an institution
    part = kb_lookup(
      read("add_institution_sub1_lookup_kb"), read("add_institution_sub1_lookup_kb_suppl"),
      university = "univ_clin_of"
    ),
    .id = "level"
  )
  path <- file.path(raw_dir, "kb_institutions.csv")
  readr::write_csv(out, path, na = "")
  cli::cli_inform("Wrote {nrow(out)} KB institutions to {.file {path}}.")
  invisible(path)
}

# One KB name table with its supplement. Repeated fields are joined with "|".
# `university`: the column with the university a university hospital belongs to.
# `is_academic_hospital_of` is another matter: teaching hospitals, which the KB
# does not count with the university.
kb_lookup <- function(names, suppl, university = NULL) {
  collapse <- function(x) {
    out <- vapply(x, \(v) paste(sort(as.character(unlist(v))), collapse = "|"), "")
    dplyr::na_if(out, "")
  }
  names |>
    dplyr::left_join(suppl, by = "inst_id") |>
    dplyr::transmute(
      kb_id = .data$inst_id,
      name = gsub("\\s+", " ", trimws(.data$name)),
      first_year = as.integer(.data$first_year),
      last_year = as.integer(.data$last_year),
      ror = .data$ror,
      sectors = collapse(.data$current_sectors),
      university_id = if (is.null(university)) NA_character_ else collapse(.data[[university]])
    ) |>
    dplyr::arrange(as.integer(.data$kb_id))
}

# One row per ROR ID with the KB institution it counts for. In this order:
# 1. curated additions (manual/kb_institutions.csv), for ROR IDs the KB lacks
# 2. university hospitals, counted with their university as in the KB
# 3. institutions; if a ROR ID has several, the one that has a sector, still
#    exists and was added last
# 4. parts of an institution that have a sector of their own
# Other parts are left out: the lookup does not say which institution they
# belong to.
build_kb_institutions <- function(kb, additions, call = rlang::caller_env()) {
  kb$ror <- normalize_ror(kb$ror)
  institutions <- kb[kb$level == "institution", ]
  parts <- kb[kb$level == "part", ]

  unknown <- setdiff(additions$kb_id, institutions$kb_id)
  known <- intersect(normalize_ror(additions$ror), hospital_rors(parts, institutions))
  if (length(unknown) > 0 || length(known) > 0) {
    cli::cli_abort(c(
      "{.file manual/kb_institutions.csv} does not fit the KB institutions.",
      if (length(unknown) > 0) c("x" = "Unknown KB ID{?s}: {.val {unknown}}"),
      if (length(known) > 0) c("x" = "The KB has {?this/these} by now, remove {?it/them}: {.val {known}}")
    ), call = call)
  }

  current <- institutions |>
    dplyr::filter(!is.na(.data$ror)) |>
    dplyr::arrange(
      is.na(.data$sectors), dplyr::desc(.data$last_year), dplyr::desc(as.integer(.data$kb_id))
    )
  hospitals <- parts[parts$ror %in% hospital_rors(parts, institutions) & !is.na(parts$university_id), ]
  dplyr::bind_rows(
    dplyr::transmute(
      additions,
      ror = normalize_ror(.data$ror), .data$kb_id, .data$is_university_hospital,
      unit = .data$unit
    ),
    dplyr::transmute(
      hospitals,
      .data$ror, kb_id = .data$university_id, is_university_hospital = TRUE,
      unit = .data$name
    ),
    dplyr::transmute(current, .data$ror, .data$kb_id, is_university_hospital = FALSE),
    parts |>
      dplyr::filter(!is.na(.data$ror), !is.na(.data$sectors)) |>
      dplyr::transmute(.data$ror, .data$kb_id, is_university_hospital = FALSE)
  ) |>
    dplyr::distinct(.data$ror, .keep_all = TRUE) |>
    dplyr::left_join(
      dplyr::distinct(
        dplyr::select(kb, "kb_id", kb_name = "name", kb_sectors = "sectors", "level"),
        .data$kb_id, .keep_all = TRUE
      ),
      by = "kb_id"
    ) |>
    add_kb_groups(institutions) |>
    dplyr::arrange(.data$ror) |>
    dplyr::select(dplyr::all_of(jn_schema("kb_institutions")$column))
}

# The Max Planck Society and the Fraunhofer-Gesellschaft are one legal entity
# with many institutes, each with an entry of its own in the KB. Helmholtz
# centres and Leibniz institutes are independent, so they stay on their own.
kb_societies <- c(mpg = "3990", fhg = "4117")

# The top level (`kb_group`) and the part of it a ROR ID stands for (`kb_unit`):
# a university and its hospital, a society and its institute. No unit: the ROR
# ID is that of the group itself.
add_kb_groups <- function(x, institutions) {
  society <- rep(NA_character_, nrow(x))
  for (sector in names(kb_societies)) {
    member <- grepl(paste0("(^|[|])", sector, "($|[|])"), dplyr::coalesce(x$kb_sectors, ""))
    society[member & kb_societies[[sector]] %in% institutions$kb_id] <- kb_societies[[sector]]
  }
  x |>
    dplyr::mutate(
      kb_group_id = dplyr::coalesce(society, .data$kb_id),
      kb_group = dplyr::if_else(
        is.na(society), .data$kb_name,
        institutions$name[match(society, institutions$kb_id)]
      ),
      kb_unit = dplyr::case_when(
        !is.na(.data$unit) ~ .data$unit,
        # "Restkategorie MPG" is the KB's entry for articles without an institute
        .data$kb_group_id != .data$kb_id & !startsWith(.data$kb_name, "Restkategorie") ~ .data$kb_name
      )
    )
}

# ROR IDs of university hospitals that belong to exactly one university
hospital_rors <- function(parts, institutions) {
  parts$ror[!is.na(parts$ror) & parts$university_id %in% institutions$kb_id]
}
