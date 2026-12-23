# Tables in the jnanalytics data model

Tables in the jnanalytics data model

## Usage

``` r
jn_tables()
```

## Value

A character vector of table names, in the order of the schema.

## Examples

``` r
jn_tables()
#>  [1] "journals"                     "journal_issns"               
#>  [3] "agreements"                   "agreement_journals"          
#>  [5] "agreement_institutions"       "kb_institutions"             
#>  [7] "institutions"                 "portfolios"                  
#>  [9] "openapc"                      "articles"                    
#> [11] "article_first_authors"        "article_agreements"          
#> [13] "journal_year"                 "journal_year_country"        
#> [15] "journal_year_country_license" "agreement_journal_year"      
#> [17] "journal_year_license"         "release"                     
#> [19] "agreement_articles"           "article_overview"            
#> [21] "agreement_institution_year"  
```
