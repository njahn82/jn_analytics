institutions <- tibble::tibble(
  institution = c("A U", "B U"), ror_id = c("https://ror.org/01y9bpm73", NA),
  country = c("DEU", "GBR")
)
article <- function(doi, institution = "A U", ...) {
  tibble::tibble(institution = institution, period = "2024", euro = "1000.6", doi = doi, is_hybrid = "TRUE", ...)
}

test_that("both OpenAPC files become one table by DOI", {
  raw <- combine_openapc(
    apc = dplyr::bind_rows(article("10.1/AB"), article("10.1/c", "B U"), article(NA), article("10.1/D")),
    agreements = article("10.1/d", agreement = "wiley2024deal", opt_out = "FALSE"),
    institutions = institutions
  )
  out <- build_openapc(raw)
  # lower case, no rows without DOI, and the agreement wins over the charge
  expect_setequal(out$doi, c("10.1/ab", "10.1/c", "10.1/d"))
  row <- function(doi) out[out$doi == doi, ]
  expect_equal(row("10.1/d")$agreement, "wiley2024deal")
  expect_equal(row("10.1/d")$is_opt_out, FALSE)
  expect_equal(row("10.1/ab")$agreement, NA_character_)
  expect_equal(row("10.1/ab")$euro, 1001L)
  expect_equal(row("10.1/ab")$country_code, "DE")
  expect_equal(row("10.1/c")$ror, NA_character_)
  expect_equal(row("10.1/c")$country_code, "GB")
})

test_that("changes in the OpenAPC files stop the update", {
  expect_error(
    combine_openapc(article("10.1/a", "C U"), article("10.1/b", agreement = "x"), institutions),
    "without an entry"
  )
  expect_error(
    combine_openapc(article("10.1/a"), article("10.1/b", agreement = NA_character_), institutions),
    "without an agreement"
  )
})

test_that("the source file fits the schema", {
  dir <- test_path("..", "..", "data-raw")
  skip_if_not(file.exists(file.path(dir, "openapc.csv.gz")), "data-raw/ not available")
  out <- jn_read_openapc(dir)
  expect_gt(mean(stats::na.omit(out$agreement[out$country_code == "DE"]) %in% agreements$agreement_id), 0.9)
})
