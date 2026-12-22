test_that("jn_sql() fills in datasets and years", {
  config <- jn_bq_config(project = "p", dataset = "d", openalex = "o.w", crossref = "c.s")
  sql <- jn_sql("articles", config, year_min = 2016L, year_max = 2026L)
  expect_match(sql, "`p.d.journal_issns`", fixed = TRUE)
  expect_match(sql, "`o.w.works`", fixed = TRUE)
  expect_match(sql, "`c.s.snapshot`", fixed = TRUE)
  expect_match(sql, "BETWEEN 2016 - 2 AND 2026 + 1", fixed = TRUE)
  expect_no_match(sql, "{{", fixed = TRUE)
})

test_that("jn_sql() rejects unknown templates", {
  expect_snapshot(jn_sql("nope"), error = TRUE)
})

test_that("filter_jct_sources() keeps all ISSNs of matching sources", {
  sources <- tibble::tibble(
    openalex_source_id = c("S1", "S1", "S2"),
    issn_l = c("0360-0300", "0360-0300", "2153-2184"),
    issn = c("0360-0300", "1557-7341", "2153-2184")
  )
  out <- filter_jct_sources(sources, c("1557-7341", NA))
  expect_equal(out$issn, c("0360-0300", "1557-7341"))
})

test_that("articles.sql returns the columns of the schema, in order", {
  sql <- jn_sql("articles")
  final <- sub(".*\n\\)\n\nSELECT\n(.*?)\nFROM works\n.*", "\\1", sql)
  lines <- trimws(strsplit(final, ",\n")[[1]])
  columns <- ifelse(
    grepl(" AS ", lines),
    sub(".* AS ([a-z_]+)$", "\\1", lines),
    sub("^[a-z_]+\\.", "", lines)
  )
  expect_equal(columns, jn_schema("articles")$column)
})

test_that("articles.sql takes its works from Crossref, by ISSN and issued year", {
  sql <- jn_sql("articles", year_min = 2016L, year_max = 2026L)
  expect_match(sql, "CROSS JOIN UNNEST(cr.issn) AS record_issn", fixed = TRUE)
  expect_match(sql, "ON ji.issn = UPPER(record_issn)", fixed = TRUE)
  expect_match(sql, "FROM record_journals AS rj\n  LEFT JOIN openalex\n", fixed = TRUE)
  expect_match(sql, "EXTRACT(YEAR FROM cr.issued) AS pub_year,", fixed = TRUE)
  # Both reads of the snapshot use its partitions
  expect_length(gregexpr("cr.issued >= DATETIME(2016, 1, 1", sql, fixed = TRUE)[[1]], 2)
})

test_that("jn_bq_fields() carries schema types and descriptions", {
  skip_if_not_installed("bigrquery")
  fields <- jn_bq_fields("agreements")
  expect_equal(vapply(fields, `[[`, "", "name"), jn_schema("agreements")$column)
  expect_equal(fields[[6]]$type, "DATE")
  expect_match(fields[[1]]$description, "ESAC")
})

test_that("every table in the build order has a complete template", {
  for (name in jn_build_order()) {
    expect_no_match(jn_sql(name), "{{", fixed = TRUE)
  }
})

test_that("aggregate templates return the schema columns, in order", {
  final_columns <- function(sql) {
    select <- tail(strsplit(sql, "\nSELECT\n", fixed = TRUE)[[1]], 1)
    select <- sub("\nFROM .*", "", select)
    lines <- trimws(strsplit(select, ",\n")[[1]])
    ifelse(grepl(" AS ", lines), sub(".* AS ([a-z_]+)$", "\\1", lines), sub("^[a-z_]+\\.", "", lines))
  }
  for (name in c("journal_year", "journal_year_country", "journal_year_license", "journal_year_country_license", "agreement_journal_year", "agreement_articles", "agreement_institution_year", "article_overview", "institutions")) {
    expect_equal(final_columns(jn_sql(name)), jn_schema(name)$column, label = name)
  }
})

test_that("aggregates count the flip year and earlier years as hybrid", {
  for (name in c("journal_year", "journal_year_country", "journal_year_license",
                 "journal_year_country_license", "agreement_journal_year")) {
    expect_match(jn_sql(name), "a.pub_year <= j.oa_flip_year", fixed = TRUE, label = name)
  }
})

test_that("article templates return the schema columns, in order", {
  selects <- grep("^SELECT doi", strsplit(jn_sql("article_first_authors"), "\n")[[1]], value = TRUE)
  expect_length(selects, 2)
  for (line in selects) {
    columns <- sub(".* AS ", "", trimws(strsplit(sub("^SELECT (.*)$", "\\1", line), ",")[[1]]))
    expect_equal(columns, jn_schema("article_first_authors")$column)
  }

  select <- tail(strsplit(jn_sql("article_agreements"), "\nSELECT\n", fixed = TRUE)[[1]], 1)
  lines <- trimws(strsplit(sub("\nFROM .*", "", select), ",\n")[[1]])
  expect_equal(sub("^[a-z]+\\.", "", lines), jn_schema("article_agreements")$column)
})

test_that("article tables are created partitioned by pub_year", {
  tbl <- list(project = "p", dataset = "d", table = "articles")
  sql <- bq_create_table_sql(tbl, "SELECT 1", bq_partition_clause("articles"))
  expect_equal(
    sql,
    "CREATE OR REPLACE TABLE `p.d.articles`\nPARTITION BY RANGE_BUCKET(pub_year, GENERATE_ARRAY(2000, 2100, 1))\nAS\nSELECT 1"
  )
  expect_equal(bq_partition_clause("journal_year"), "")
  expect_match(
    bq_partition_clause("agreement_articles"),
    "RANGE_BUCKET(pub_year, GENERATE_ARRAY(2000, 2100, 1))\nCLUSTER BY agreement_id, ror",
    fixed = TRUE
  )
  expect_equal(
    bq_create_table_sql(list(project = "p", dataset = "d", table = "journal_year"), "SELECT 1"),
    "CREATE OR REPLACE TABLE `p.d.journal_year`\nAS\nSELECT 1"
  )
})

test_that("partitioning_changes() detects tables to drop before a rebuild", {
  partitioned <- list(rangePartitioning = list(field = "pub_year"))
  expect_true(partitioning_changes("articles", list()))
  expect_false(partitioning_changes("articles", partitioned))
  expect_false(partitioning_changes("journal_year", list()))
  expect_true(partitioning_changes("journal_year", partitioned))
})

test_that("a parent counts only if the agreement lists two institutions whose only parent it is", {
  sql <- jn_sql("article_agreements")
  # The period is checked with the date of Crossref, not of OpenAlex
  expect_match(sql, "    a.pub_date,\n", fixed = TRUE)
  expect_no_match(sql, "publication_date", fixed = TRUE)
  expect_match(sql, "IF(pc.listed_children >= 2, 'parent', 'parent_single')", fixed = TRUE)
  expect_match(sql, "COUNT(DISTINCT IF(n_parents = 1, inst_id, NULL)) AS listed_children", fixed = TRUE)
  expect_match(jn_sql("agreement_journal_year"), "match_type IN ('direct', 'child', 'parent')", fixed = TRUE)
})

test_that("agreement_articles attributes works to their closest matches", {
  sql <- jn_sql("agreement_articles")
  expect_match(sql, "WHERE has_close_match AND match_type IN ('direct', 'child')", fixed = TRUE)
  expect_match(sql, "ror_author AS ror,\n    'parent' AS match_type", fixed = TRUE)
  expect_match(sql, "WHERE NOT has_close_match", fixed = TRUE)
})

test_that("article_overview keeps lists sorted, complete and in the schema", {
  sql <- jn_sql("article_overview")
  lists <- jn_schema("article_overview")$column[jn_schema("article_overview")$type == "string list"]
  for (col in lists) expect_match(sql, paste0("IFNULL\\([a-z]\\.", col, ", \\[\\]\\) AS ", col), label = col)
  expect_match(sql, "LOWER(fa.ror) = aa.ror_author", fixed = TRUE)
  skip_if_not_installed("bigrquery")
  fields <- jn_bq_fields("article_overview")
  modes <- vapply(fields, `[[`, "", "mode")
  expect_equal(vapply(fields, `[[`, "", "name")[modes == "REPEATED"], lists)
})

test_that("institutions covers first authors and participants, one row per ROR ID", {
  sql <- jn_sql("institutions")
  expect_match(sql, "article_first_authors", fixed = TRUE)
  expect_match(sql, "agreement_institutions", fixed = TRUE)
  expect_match(sql, "PARTITION BY LOWER(ror)", fixed = TRUE)
})

test_that("eligible works count in the country of the matched institution", {
  sql <- jn_sql("journal_year_country")
  expect_match(sql, "LOWER(fa.ror) = aa.ror_author", fixed = TRUE)
  expect_match(sql, "e.country_code = f.country_code", fixed = TRUE)
  # Built after the matches they read
  order <- jn_build_order()
  expect_gt(match("journal_year", order), match("article_agreements", order))
  expect_gt(match("journal_year_country", order), match("article_agreements", order))
})
