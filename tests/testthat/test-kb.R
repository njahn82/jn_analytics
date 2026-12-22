kb <- function() {
  tibble::tribble(
    ~level, ~kb_id, ~name, ~first_year, ~last_year, ~ror, ~sectors, ~university_id,
    "institution", "1", "Universität A", 1000L, 9999L, "https://ror.org/01y9bpm73", "uni", NA,
    "institution", "2", "FH B, old name", 1000L, 1999L, "https://ror.org/042xxdh20", NA, NA,
    "institution", "3", "FH B", 1000L, 9999L, "https://ror.org/042xxdh20", "fh", NA,
    "institution", "4", "Klinikum A", 1000L, 9999L, "https://ror.org/021ft0n22", NA, NA,
    "part", "5", "Universitätsmedizin A", 1000L, 9999L, "https://ror.org/021ft0n22", NA, "1",
    "part", "6", "Klinik of two universities", 1000L, 9999L, "https://ror.org/05hgh1g19", NA, "1|3",
    "part", "7", "Fakultät", 1000L, 9999L, "https://ror.org/05vs9tj88", NA, NA,
    "part", "8", "Fraunhofer C", 1000L, 9999L, "https://ror.org/03tevfg71", "fhg", NA
  )
}
additions <- function(ror = "https://ror.org/04jc43x05", kb_id = "1") {
  tibble::tibble(ror = ror, kb_id = kb_id, is_university_hospital = TRUE, unit = "Klinikum B", reason = "test")
}

test_that("build_kb_institutions() gives each ROR ID one institution", {
  out <- build_kb_institutions(kb(), additions())
  expect_equal(anyDuplicated(out$ror), 0)
  id <- rlang::set_names(out$kb_id, sub("https://ror.org/", "", out$ror))
  # the hospital counts with its university, also if the KB lists it twice
  expect_equal(id[["021ft0n22"]], "1")
  expect_equal(id[["04jc43x05"]], "1")
  hospital <- rlang::set_names(out$is_university_hospital, names(id))
  expect_equal(unname(hospital[c("01y9bpm73", "021ft0n22", "04jc43x05")]), c(FALSE, TRUE, TRUE))
  # the current name wins
  expect_equal(id[["042xxdh20"]], "3")
  # parts count only with a sector of their own
  expect_equal(id[["03tevfg71"]], "8")
  expect_disjoint(names(id), c("05hgh1g19", "05vs9tj88"))
  expect_no_error(jn_validate(out, "kb_institutions"))
})

test_that("hospitals and institutes keep their name below the top level", {
  society <- tibble::tibble(
    level = "institution", kb_id = c("4117", "9", "10"),
    name = c("Fraunhofer-Gesellschaft", "Fraunhofer D", "Restkategorie FHG"),
    first_year = 1000L, last_year = 9999L, sectors = "fhg",
    ror = paste0("https://ror.org/", c("05hkkdn48", "00trw9c49", "00px80p03"))
  )
  out <- build_kb_institutions(dplyr::bind_rows(kb(), society), additions())
  row <- function(ror) out[out$ror == paste0("https://ror.org/", ror), ]
  expect_equal(row("021ft0n22")$kb_unit, "Universitätsmedizin A")
  expect_equal(row("04jc43x05")$kb_unit, "Klinikum B")
  expect_equal(row("01y9bpm73")$kb_unit, NA_character_)
  # an institute belongs to the society, which itself has no unit
  expect_equal(row("00trw9c49")$kb_group, "Fraunhofer-Gesellschaft")
  expect_equal(row("00trw9c49")$kb_unit, "Fraunhofer D")
  expect_equal(row("05hkkdn48")$kb_unit, NA_character_)
  expect_equal(row("05hkkdn48")$kb_group_id, "4117")
  expect_equal(row("00px80p03")$kb_group_id, "4117")
  expect_equal(row("00px80p03")$kb_unit, NA_character_)
})

test_that("curated additions that do not fit the KB stop the build", {
  expect_error(build_kb_institutions(kb(), additions(kb_id = "99")), "Unknown KB ID")
  expect_error(
    build_kb_institutions(kb(), additions(ror = "https://ror.org/021ft0n22")),
    "by now"
  )
})

test_that("kb_lookup() joins names with sectors and universities", {
  names <- tibble::tibble(inst_id = c("2", "1"), name = c("B  \n clinic", "A"))
  suppl <- tibble::tibble(
    inst_id = c("1", "2"), first_year = 1000, last_year = 9999, ror = NA_character_,
    current_sectors = list(c("uni", "hgf"), character()), univ_clin_of = list(character(), "1")
  )
  out <- kb_lookup(names, suppl, university = "univ_clin_of")
  expect_equal(out$name, c("A", "B clinic"))
  expect_equal(out$sectors, c("hgf|uni", NA))
  expect_equal(out$university_id, c(NA, "1"))
})

test_that("the bundled KB institutions cover the large German ones", {
  sector <- function(ror) kb_institutions$kb_sectors[match(paste0("https://ror.org/", ror), kb_institutions$ror)]
  expect_equal(sector(c("01y9bpm73", "021ft0n22", "04t3en479")), c("uni", "uni", "hgf|uni"))
})
