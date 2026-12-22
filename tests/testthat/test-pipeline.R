test_that("the targets pipeline is valid and builds tables in order", {
  skip_if_not_installed("targets")
  pipeline <- test_path("..", "..", "_targets.R")
  skip_if_not(file.exists(pipeline), "_targets.R not available")
  withr::local_dir(dirname(pipeline))
  expect_no_error(targets::tar_validate())
  edges <- targets::tar_network(targets_only = TRUE)$edges
  upstream <- function(x) edges$from[edges$to == x]
  expect_contains(upstream("bq_articles"), c("upload_journal_issns", "sql_articles", "snapshots"))
  expect_disjoint(upstream("bq_articles"), c("upload_portfolios", "upload_agreements"))
  for (target in c("bq_agreement_journal_year", "bq_journal_year", "bq_journal_year_country")) {
    expect_contains(upstream(target), "bq_article_agreements")
  }
  expect_setequal(
    upstream("hf_release"),
    c(
      "export_tables", "export_articles", "export_article_first_authors",
      "export_article_agreements", "export_agreement_articles",
      "export_article_overview"
    )
  )
  expect_equal(upstream("export_articles"), "bq_articles")
  expect_contains(upstream("bq_agreement_institution_year"), "bq_agreement_articles")
  expect_contains(upstream("export_tables"), "bq_agreement_institution_year")
  expect_contains(upstream("bq_institutions"), "bq_article_first_authors")
  expect_contains(upstream("export_tables"), "bq_institutions")
})
