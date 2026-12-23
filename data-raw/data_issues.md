# Data issues found while building the dashboard

Noted on 22 December 2026 in `jn_analytics_quarto`. All figures refer to the
release of 2026-11-18 (OpenAlex 2026-10-14, Crossref 2026/09, JCT 2026-11-09)
and count research articles (`work_type` `article` or `review`), unless stated
otherwise.

**Status, 23 December 2026.** The build of 22 December 2026 brings in the corrections for
1, 2, 4, 7, 11, 14, 15 and the first part of 3. I compared it with the release of
18 November 2026, see [After the build](#after-the-build-of-22-december-2026).

The queries run with the `duckdb` command line tool in a folder that contains
`my_data/` with the article tables, for example `jn_analytics_quarto`.

| | Issue | Size | Where to fix it |
|---|---|---|---|
| 1 | Repository DOIs counted as subscription articles | 4,155 articles in 2025, RWTH Aachen 55% instead of 84% open access | Crossref now decides in `inst/sql/articles.sql`, waits for the build |
| 2 | `kar52025bibsam` starts in the year 5202 | 1 agreement | Corrected in `data-raw/manual/exclusions.csv` |
| 3 | Institutions listed under a ROR ID without articles | 8 Max Planck and 8 Federation University agreements, more candidates | Max Planck, Federation University and Jülich corrected in `data-raw/manual/institution_corrections.csv`, others open |
| 4 | Registry file is out of date | 147 agreements had an inferred period | Fixed, waits for the build |
| 5 | *Angewandte Chemie* is counted twice | 5,350 articles in 2025 | Your decision |
| 6 | Short reports and meeting abstracts typed as articles | *Reactions Weekly* 16,819 in 2025, others unknown | New build, then your decision |
| 7 | Crossref snapshot is older than OpenAlex | 117,686 articles in 2026 | They no longer count as subscription (see 1); a newer snapshot brings them back |
| 8 | Institution names differ between agreement lists, some are wrong | 634 of 1,097 institutions in German agreements have several names | `data-raw/manual/institution_corrections.csv`, or one name per ROR ID |
| 9 | German institutions are not coded as in the KB | University and hospital are separate entries, 214 institutes of three research organisations stand alone | Table `kb_institutions` added, used on the dashboard, waits for the build |
| 10 | No article titles in the release | All articles | Your decision, then `inst/sql/articles.sql` |
| 11 | Most institutions have no name in the release | 47% to 54% of the articles at Elsevier and Springer Nature in 2025, 40% at Wiley | One table with name and country per ROR ID, with issue 8 |
| 12 | Agreements that end in 2024 have no later record | About 20,000 articles in 2025 look as if they were outside any agreement | Registry file, with issue 4 |
| 13 | `wiley2023julac` (Hong Kong) lists the Japanese participants of another agreement | 5,485 articles in 2025 | Correct list needed, then `data-raw/manual/institution_corrections.csv` |
| 14 | Eligible articles are counted by country of the consortium | New Zealand 0 instead of about 4,300 articles in 2025 | Corrected in `inst/sql/journal_year_country.sql`, waits for the build, then `site/R/figures.R` |
| 15 | Journals listed under an old ISSN-L | 581 journals without an OA model, 9 of them with 4,207 articles from 2019 on | Corrected in `R/reference.R`, waits for the build; two curated journals are your decision |

**Snapshots in BigQuery on 22 December 2026:** Crossref 2026/11, OpenAlex still
2026-10-14 as in the release. A build now brings in the corrections and the newer
Crossref records (7). The corrections OpenAlex has made since October (6, and
the publisher's DOI for some records in 1) need a newer OpenAlex snapshot.

## 1. Repository DOIs counted as subscription articles

- [x] Corrected in the code
- [x] Checked after the build: RWTH Aachen 83.0%, Jülich 86.3%, Bayreuth 87.7%

Some works carry the DOI of a university repository, while OpenAlex gives the
journal as their source. They are not in Crossref, so they have no licence
there and count as subscription articles in hybrid journals.

For two examples the publisher's article is in the release as well, so the
article is counted twice:

| Repository record | Publisher's article |
|---|---|
| `10.18154/rwth-2025-08354` | `10.1016/j.eneco.2025.108891`, CC BY |
| `10.34734/fzj-2025-04858` | `10.1016/j.energy.2025.139273`, CC BY |

Open access in hybrid journals in 2025, first authors at institutions listed in
an agreement:

| Institution | Articles | Not in Crossref | Open access now | Without them |
|---|---:|---:|---:|---:|
| RWTH Aachen | 1,873 | 645 | 55.0% | 83.9% |
| Forschungszentrum Jülich | 851 | 273 | 58.3% | 85.8% |
| Bayreuth | 561 | 195 | 58.1% | 89.1% |
| DESY | 205 | 49 | 64.4% | 84.6% |
| GSI | 157 | 45 | 61.1% | 85.7% |

Among the subscription articles of the DEAL agreements in 2025 they make up 555
of 3,813 for Elsevier, 237 of 1,279 for Wiley and 216 of 3,600 for Springer
Nature.

```sql
-- issue 1: DOIs that are not in Crossref, by prefix
SELECT split_part(doi, '/', 1) AS prefix, count(*) AS articles, any_value(doi) AS example
FROM 'my_data/articles/articles_2025.parquet'
WHERE work_type IN ('article', 'review') AND NOT is_in_crossref
GROUP BY prefix ORDER BY articles DESC LIMIT 12;
```

**What a new build does.** On 22 December 2026 OpenAlex listed far fewer of
these records with a journal as source. For the two examples above it now
returns the publisher's article.

| Prefix | Release, 2025 | OpenAlex on 22 December |
|---|---:|---:|
| 10.18154 (RWTH Aachen) | 1,723 | 130 |
| 10.34734 (Jülich) | 866 | 111 |
| 10.15495 (Bayreuth) | 267 | 7 |

**Decision (22 December 2026).** Crossref decides which works count, as in
hoaddata. OpenAlex only adds the ISSN matches, affiliations with author roles,
work types and the additional open access status.

**Done.** `articles.sql` takes the Crossref records that carry an ISSN of a
journal (`journal_issns`), in the year of `issued`. Repository DOIs and preprints
have no such ISSN. The query is valid and reads 108 GB instead of 144, because
the Crossref table is split by year of `issued`.

**What changes with the build**

- 8% of the research articles move to the following year, because the year now
  comes from Crossref. The yearly totals from 2019 to 2025 change by about 1% at
  most, 2026 gains about 9% (counted among the articles of the current release).
- Records that OpenAlex does not have are kept with `work_type` `unknown`. They
  are not among the research articles.
- `is_in_crossref` is always `TRUE`; the dashboard still filters on it.
  `pub_year_openalex` replaces `pub_year_crossref`.

**Agreement periods.** `article_agreements.sql` checks them with the Crossref date
as well (new column `articles.pub_date`), as in hoaddata. So an article's year and
its agreement fit together. Where Crossref has only a year or a month, the
snapshot has its first day: in a sample of 5,000 articles from 2019, 11% are dated
1 January. Such an article misses an agreement that starts later in that year.
How many there are can be counted after the build.

## 2. `kar52025bibsam` starts in the year 5202

- [x] Fixed: excluded, and the build stops at years outside 2010 to 2035

The JCT has a mistyped agreement ID. The build reads the year from it and gives
the agreement the period 5202-01-01 to 5202-12-31. The correct agreement,
`kar2025bibsam` (2025 to 2029), is in the data and has articles.

```sql
-- issue 2: agreements with an impossible period
SELECT agreement_id, agreement_name, start_date, end_date, is_period_inferred
FROM 'my_data/agreements.parquet'
WHERE start_date > DATE '2035-01-01' OR end_date < start_date;
```

**Suggestion.** Add `kar52025bibsam` to `exclusions.csv`. A check in the build
that stops at start years outside 2010 to 2035 would find the next case.

## 3. Institutions listed under a ROR ID without articles

- [x] Max Planck Society
- [x] Federation University Australia
- [x] Forschungszentrum Jülich in `sage2026gac` (listed as `033gess63`)
- [ ] Other candidates checked

The JCT lists some participants under a ROR ID that OpenAlex does not use for
their articles. The agreement then has too few articles, or none.

**Max Planck Society.** The society is `https://ror.org/01hhn8329`. These eight
agreements list only the Max Planck Digital Library (`0061msm67`) or
`055pgv213`:

- `0061msm67`: `cam2025mpdl`, `compbio2024mpdl`, `mal2025mpdl`, `rsc2023mpdl`
- `055pgv213`: `portpress2021mpdl`, `portpress2024mpdl`, `portpress2026mpdl`, `sage2026gac`

All seven `mpdl` agreements have no articles at all.

**Federation University Australia.** Eight agreements list `04wvr3489`, which
has no articles. 16 others list `05qbzwv83`, which has 1,484. The eight are
`acm2024caul`, `apa2025caul`, `cam2025caul`, `csiro2025caul`, `sage2026caul`,
`sn2025caul`, `wiley2025caul` and `wiley2026caul`.

The next query lists more candidates: an ID with almost no articles whose name
also appears with an ID that has many. Some are different institutions with the
same name, such as the two universities of Notre Dame, so each needs a look.

```sql
-- issue 3: the same name with and without articles
WITH articles AS (
  SELECT ror, count(DISTINCT doi) AS n
  FROM read_parquet('my_data/article_first_authors/*.parquet') GROUP BY ror
), listed AS (
  SELECT i.ror, lower(trim(i.inst_name)) AS name,
    count(DISTINCT i.agreement_id) AS agreements, coalesce(any_value(a.n), 0) AS n
  FROM 'my_data/agreement_institutions.parquet' i LEFT JOIN articles a USING (ror)
  WHERE i.inst_name IS NOT NULL GROUP BY 1, 2
)
SELECT few.name, few.ror AS listed_ror, few.n AS its_articles, few.agreements,
  many.ror AS other_ror, many.n AS other_articles
FROM listed few JOIN listed many USING (name)
WHERE few.n <= 5 AND many.n >= 200
ORDER BY few.agreements DESC, other_articles DESC;
```

**Done** for the three cases above: other agreements in the same lists name the
same institution with the right ROR ID.

**Not every candidate is the same mistake.** In `sn2022bibsam` names and ROR IDs
seem to have slipped against each other: `019gpcj13` appears as Sveriges
lantbruksuniversitet there and as Patent- och registreringsverket in five other
agreements. All participants may still be listed with a correct ROR ID, so an
`add` or `remove` line could do harm. Worth a look next:

| Institution | Listed as | Has articles as | Agreements |
|---|---|---|---:|
| Norwich Bioscience Institutes / NBI Partnership | `006t72359` | `055zmrh94` | 10 |
| Instituto de Biología Molecular y Celular del Cáncer de Salamanca | `043vr8e29` | `02f40zc51` is the university | 10 |
| University of Oslo Library | `011sx0d94` | `01xtthb56` | 2 |

## 4. Registry file is out of date

- [x] Fixed on 22 December 2026

The ESAC registry is now the OA Forward Registry
(<https://oaforward.org/portfolio/registry-of-open-publishing-agreements/>).
`combine.R` in the separate `jct_data` repository reads it, and `esac_df.csv` has 1,763
agreements instead of 1,514. In `agreements`, 113 periods changed, 127 agreements
got a country, and 2 periods are still inferred (149 before).

The effect on eligible articles is small, because journals and institutions come
from the JCT: 286 more articles worldwide in 2025, none in Germany (local
estimate by year; 2026 not measured).

The new registry no longer has publication numbers.

### Forum 13+ list compared, 22 December 2026

The [list of Forum 13+](https://forum13plus.de/articles/vertraege.html) (16 April 2026) has 37 publish
and read agreements for journals in Germany. 31 are in the OA Forward Registry. Not found there:

- American Chemical Society, Helmholtz, 2026 (the registry has `acs2023helmholtz` until 2025)
- Association for Computing Machinery, Fraunhofer, 2026 to 2028 (`acm2025fg` until 2025)
- IEEE, Fraunhofer, 2026 to 2028 (`ieee2023fg` until 2025)
- IEEE, Helmholtz, 2023 to 2025 (Forum 13+ leaves the model open)
- SCOAP3, Helmholtz and TIB, 2025 to 2027 (several publishers)

`bmj2026gac` is in the registry, but JCT has no journal and institution lists for it.

## 5. *Angewandte Chemie* is counted twice

- [ ] Decided

Wiley publishes the journal in a German edition (`0044-8249`, DOIs
`10.1002/ange.…`) and an international edition (`1433-7851`, `10.1002/anie.…`).
Each article has a DOI in both. In 2025 this concerns 5,350 articles, about 2%
of the articles in Wiley's hybrid journals. In `wiley2024deal` the German
edition accounts for 436 of 11,520 articles.

Shares hardly change (`wiley2024deal`: 88.9% with and without the German
edition). The number of articles does.

```sql
-- issue 5: articles with a DOI in both editions
SELECT de.pub_year, count(*) AS in_both
FROM read_parquet('my_data/articles/articles_20*.parquet') de
JOIN read_parquet('my_data/articles/articles_20*.parquet') en
  ON en.doi = replace(de.doi, '10.1002/ange.', '10.1002/anie.')
WHERE de.doi LIKE '10.1002/ange.%' AND de.pub_year BETWEEN 2019 AND 2025
  AND de.work_type IN ('article', 'review') AND en.work_type IN ('article', 'review')
GROUP BY de.pub_year ORDER BY de.pub_year;
```

**To decide.** Leave out the German edition where the international one exists,
or keep both and say so in the documentation.

## 6. Short reports and meeting abstracts typed as articles

- [ ] *Reactions Weekly* gone: not yet, the build still uses OpenAlex of 14 October
- [ ] Decided what to do about meeting abstracts

***Reactions Weekly*** (Springer Nature, `0114-9954`) prints short case reports
without a named author. With 16,819 records in 2025 it is the largest hybrid
journal in the data. Without it, the open access share of Springer Nature's
hybrid journals in 2025 is 23.0% instead of 21.9%. OpenAlex no longer types any
of its records from 2025 as `article` or `review`. That needs a newer OpenAlex
snapshot: the build of 22 December 2026 still has the same 16,819 records.

**Meeting abstracts** remain. In *Alzheimer's & Dementia* 84% of the 7,111
articles from 2025 have no references in Crossref. The record I looked at
(`10.1002/alz70861_108818`) is an abstract from a supplement. OpenAlex still
lists 6,435 articles for this journal and year. *European Heart Journal*,
*Annals of Oncology* and *CHEST Journal* look similar. How many there are in
total is not known: a missing reference list is only a hint.

In 2026 the *American Journal of Respiratory and Critical Care Medicine* (Oxford
University Press, DOIs `10.1093/ajrccm/…`) has 7,687 articles instead of 474 in
2025, and 95% of them have no references. Its open access share falls from 58% to
1%. Probably these are the abstracts of the annual conference. I have not looked
at single records.

```sql
-- issue 6: large journals where most articles have no references
SELECT j.title, a.issn_l, j.publisher, count(*) AS articles,
  round(100 * avg((NOT a.has_references)::INT)) AS pct_without_references,
  round(100 * avg((a.n_authors = 0)::INT)) AS pct_without_authors
FROM 'my_data/articles/articles_2025.parquet' a JOIN 'my_data/journals.parquet' j USING (issn_l)
WHERE a.work_type IN ('article', 'review')
GROUP BY 1, 2, 3
HAVING count(*) >= 1000 AND (pct_without_references >= 60 OR pct_without_authors >= 60)
ORDER BY articles DESC;
```

**How much could it be?** 11.1% of all 2,770,821 articles from 2025 have no
references in Crossref: 39.9% at Oxford University Press, 39.3% at Cambridge
University Press, 25.2% at Wolters Kluwer, 13.7% at Elsevier. Without them the
open access share in 2025 is 41.4% instead of 39.5%, at Oxford 56.6% instead of
49.1%. This is an upper limit, because some publishers do not deposit references
for regular articles.

**To decide.** `CLAUDE.md` rules out supplement filters in SQL. If that stays, a
sentence in the documentation would help. OpenAlex also gives the issue (here
"S7") and the page ("e108818"), which would identify many supplements.

## 7. Crossref snapshot is older than OpenAlex

- [x] Missing articles no longer count as subscription (see 1)
- [x] Newer Crossref snapshot (2026/11)

The release combines OpenAlex from October with Crossref from September 2026.
117,686 of the 2,530,093 articles from 2026 (4.7%) have no Crossref record,
compared with 0.2% in 2025. In hybrid journals they count as subscription. The
dashboard ends in 2025 and is not affected.

```sql
-- issue 7: articles without a Crossref record, by year
SELECT pub_year, count(*) AS articles, count(*) FILTER (NOT is_in_crossref) AS not_in_crossref
FROM read_parquet('my_data/articles/articles_202[56].parquet')
WHERE work_type IN ('article', 'review') GROUP BY pub_year ORDER BY pub_year;
```

**Next build.** The Crossref snapshot 2026/11 is newer than the OpenAlex one, so
most of these articles should have a record then. Since Crossref decides which
works count, an article without a record can no longer appear as subscription.

## 8. Institution names differ between agreement lists, some are wrong

- [x] Names to show come from the new table `institutions`, see 11
- [ ] Wrong ROR IDs in the lists: where the ID and not the name is wrong, the match is
      wrong too

`agreement_institutions` takes `inst_name` from the lists as it is. In the
agreements of German consortia, 634 of 1,097 ROR IDs have more than one name, up
to 13. Some names are those of the library, and some belong to another
institution. Either the name or the ROR ID is wrong there:

| ROR ID | Name in a list | Institution with this ID |
|---|---|---|
| `02msan859` | University of Frankfurt | European University Viadrina |
| `00fbnyb24` | Justus-Liebig-Universität Gießen (`sn2024deal`) | University of Würzburg |
| `038t36y30` | Amt für Neckarausbau Heidelberg (`wiley2019deal`) | Heidelberg University |
| `04nkkrh90` | Universitätsbibliothek der Ruhr-Universität Bochum | LWL-Universitätsklinikum Bochum |
| `00bxsm637` | Amerika Haus München | MTU Aero Engines |
| `01r8xsy94` | Berlin School of Business and Innovation | ESCP Business School |
| `01t4pzq33` | Max Dellbrück Zentrum | Max Bergmann Center of Biomaterials |
| `019hjw009` | Fraunhofer-Chalmers Centre | Fraunhofer ITWM |
| `02r0e4r58` | JARA Library gGmbH | Jülich Aachen Research Alliance |

I looked these up in OpenAlex. The others are not checked.

A few ROR IDs have no name on any list, for example `00nmgny79` and `03zcpvf19`.
The agreement pages show them with their ROR ID.

```sql
-- issue 8: ROR IDs with several names, most first
SELECT ror, count(DISTINCT inst_name) AS names, string_agg(DISTINCT inst_name, ' | ') AS spellings
FROM 'my_data/agreement_institutions.parquet'
GROUP BY ror HAVING count(DISTINCT inst_name) > 1 ORDER BY names DESC;
```

**Suggestion.** A table with one name per ROR ID in the release, taken from
OpenAlex or ROR in the pipeline. Check each wrong pair: with a wrong ROR ID, the
articles are matched to the wrong institution. The dashboard takes the most
common name until then, in English if two or more lists have one.

## 9. German institutions are not coded as in the KB

- [x] Table `kb_institutions` with institution, sector and university hospitals
- [x] Used on the Germany page and the DEAL pages (22 December 2026)
- [ ] Publisher pages

German institutions know the institution coding of the Kompetenznetzwerk
Bibliometrie (KB). The coding here should come close to it, otherwise
institutions will not feel represented by the figures.

At present the release takes the ROR IDs that OpenAlex assigns to the first
author. An article counts once for each of them. University hospitals are
entries of their own, and most of their articles also count for the university.
Articles of first authors in 2025, with a Crossref record:

| | University | Hospital | In both | Hospital only | Together | Open access: university | Hospital | Together |
|---|---|---|---|---|---|---|---|---|
| Göttingen | 1,443 | 533 | 478 | 55 | 1,498 | 79% | 76% | 79% |
| Heidelberg | 2,457 | 934 | 686 | 248 | 2,705 | 72% | 69% | 71% |
| Köln | 1,464 | 831 | 617 | 214 | 1,678 | 70% | 56% | 65% |
| LMU München | 3,054 | 1,082 | 1,080 | 2 | 3,056 | 69% | 61% | 69% |
| Tübingen | 1,665 | 354 | 269 | 85 | 1,750 | 76% | 66% | 75% |

The overlap differs a lot, so the universities cannot be compared as they are.
Entries with Max Planck, Fraunhofer or Leibniz institute in their name: 79, 77
and 58 in 2025.

```sql
-- issue 9: Köln, articles of the university, the hospital and both
SELECT count(*) AS together, count(*) FILTER (u AND h) AS in_both, count(*) FILTER (h AND NOT u) AS hospital_only
FROM (
  SELECT doi, bool_or(ror = 'https://ror.org/00rcxh774') AS u, bool_or(ror = 'https://ror.org/05mxhda18') AS h
  FROM 'my_data/article_first_authors/article_first_authors_2025.parquet'
  JOIN 'my_data/articles/articles_2025.parquet' USING (doi)
  WHERE work_type IN ('article', 'review') AND is_in_crossref
    AND ror IN ('https://ror.org/00rcxh774', 'https://ror.org/05mxhda18')
  GROUP BY doi
);
```

The query covers all publishers, the table only those on the dashboard, so its
numbers are higher.

**Done.** The new table `kb_institutions` gives the KB institution and its sectors
for 1,996 ROR IDs, and the level below: university hospital or institute. It comes from the public lookup tables of the KB
(`openalex-475813.oal_b_20260626`, see
<https://orion-dbs.community/collections/kb-openbib/>). The KB publishes this
coding under CC0 in OPENBIB (<https://zenodo.org/records/18429476>), so it can be
part of the release.

**Decisions (22 December 2026)**

- Only the list of institutions is used, not the KB's assignment of publications.
- As in the KB, a university hospital counts with its university. Teaching
  hospitals stay on their own.
- Max Planck and Fraunhofer institutes count with their society. Helmholtz
  centres and Leibniz institutes are independent and stay on their own.
- Agreements are still matched by the ROR IDs of the JCT.

Of the articles with a first author in Germany in 2025, 98.2% have at least one
institution with a KB coding. Counted once per KB institution, Köln has 1,797
articles instead of 1,573 for the university and 898 for the hospital (all
publishers).

| Sector | Articles 2025 | Open access |
|---|---:|---:|
| Universities | 73,777 | 76.8% |
| Helmholtz | 6,942 | 85.8% |
| Max Planck | 3,966 | 88.1% |
| Leibniz | 3,619 | 82.8% |
| Universities of applied sciences | 3,078 | 77.4% |
| Hospitals other than university hospitals | 2,232 | 47.4% |
| Fraunhofer | 1,445 | 82.5% |

An article counts in every sector of its first author's institutions, and the
KIT is both a university and Helmholtz.

**Gaps in the KB list**, added in `data-raw/manual/kb_institutions.csv`: the
university hospitals of TU München, Erlangen, Essen, Dresden, Frankfurt and Halle
have no ROR ID there, the LMU hospital has no link to its university. The ROR ID
of the Köln hospital (`05mxhda18`) also stands for the medical faculty in Kiel.
Worth telling the KB.

**Open.** The publisher pages still count German institutions by ROR ID. Some names
in the KB are out of date, e.g. "Westfälische Wilhelms-Universität Münster".

## 10. No article titles in the release

- [ ] Decided

The agreement pages have a table of the articles by access type and institution.
It shows DOI, journal, institution, access type and licence. A title would make
the articles easier to recognise, but `articles` has none. Decide whether the
pipeline should add it, which makes the article files larger.

## 11. Most institutions have no name in the release

- [x] Fixed in the code: new table `institutions`, one name per ROR ID from OpenAlex
- [x] The dashboard uses it since 22 December 2026, from a copy in its folder `data/`,
      and lists all institutions of first authors
- [x] The dashboard reads the table from the release (23 December 2026)

The figures below describe the release of 18 November 2026.

`article_first_authors` has a ROR ID for the first author's institutions, but
no name. Names are only in `agreement_institutions`, so an institution without
an agreement has none. The publisher pages of the dashboard can therefore only
list institutions that take part in an agreement with the publisher.

First authors in 2025:

| Publisher | Institutions with articles | On the publisher page | With a name on any agreement list | Articles from institutions on the page | Articles from institutions with any name | Articles without a ROR ID |
|---|---|---|---|---|---|---|
| Elsevier | 31,455 | 2,183 | 4,376 | 21.5% | 52.7% | 10.2% |
| Springer Nature | 29,176 | 2,262 | 4,424 | 21.6% | 45.7% | 10.9% |
| Wiley | 23,632 | 1,841 | 3,965 | 31.1% | 59.8% | 6.3% |

The page counts can be slightly lower, because the pages leave out articles
without a record in Crossref.

The gap depends on the country. Share of the articles of these three publishers
from institutions with a name on any list, 2025:

| Germany | United Kingdom | China | United States | Brazil | India |
|---|---|---|---|---|---|
| 95.5% | 86.0% | 60.3% | 55.7% | 4.9% | 4.2% |

The institutions shown are therefore no sample of all institutions: those with
agreements have a higher open access share. In 2025 it is 64% against 28% for all
others at Elsevier, 78% against 48% at Springer Nature and 79% against 46% at
Wiley. The median on the publisher pages must not be read as the median of all
institutions.

```sql
-- issue 11: institutions with articles, and those with a name
WITH named AS (
  SELECT DISTINCT publisher, ror
  FROM 'my_data/agreement_institutions.parquet'
  JOIN 'my_data/agreements.parquet' USING (agreement_id)
  WHERE inst_name IS NOT NULL
), first_authors AS (
  SELECT DISTINCT j.publisher, a.doi, f.ror
  FROM 'my_data/articles/articles_2025.parquet' a
  JOIN (SELECT DISTINCT issn_l, publisher FROM 'my_data/journals.parquet') j USING (issn_l)
  LEFT JOIN 'my_data/article_first_authors/article_first_authors_2025.parquet' f USING (doi)
  WHERE a.work_type IN ('article', 'review')
    AND j.publisher IN ('Elsevier', 'Springer Nature', 'Wiley')
)
SELECT f.publisher,
  count(DISTINCT f.ror) AS institutions,
  count(DISTINCT n.ror) AS on_the_page,
  count(DISTINCT f.ror) FILTER (f.ror IN (SELECT ror FROM named)) AS with_any_name,
  round(100 * count(DISTINCT doi) FILTER (n.ror IS NOT NULL) / count(DISTINCT doi), 1) AS pct_on_the_page,
  round(100 * count(DISTINCT doi) FILTER (f.ror IN (SELECT ror FROM named)) / count(DISTINCT doi), 1) AS pct_with_any_name,
  round(100 * count(DISTINCT doi) FILTER (f.ror IS NOT NULL) / count(DISTINCT doi), 1) AS pct_with_ror
FROM first_authors f LEFT JOIN named n USING (publisher, ror)
GROUP BY 1 ORDER BY 2 DESC;
```

**Suggestion.** The table with one name per ROR ID from issue 8, for all ROR IDs
in `article_first_authors` and not only those in agreements, with the country.
The dashboard could then show all institutions and mark those with an agreement.

## 12. Agreements that end in 2024 have no later record

- [x] Checked against the current registry
- [ ] Lists for the missing agreements

Of the open access articles in hybrid journals, 58.0% were listed in an
agreement in 2024 and only 50.7% in 2025. In the years before, the share had
risen every year. The drop comes largely from agreements that end on 31 December
2024 and have no later record in the release, while the articles stay open
access. Open access articles in hybrid journals by first author's country:

| Publisher | Country | Agreement until 2024 | Listed 2024 | Listed 2025 | Not listed 2024 | Not listed 2025 |
|---|---|---|---:|---:|---:|---:|
| Springer Nature | Italy | `sc2020crui` | 3,934 | 183 | 547 | 4,416 |
| Wiley | Canada | `wiley2023crkn` | 3,804 | 300 | 482 | 4,693 |
| Wiley | Spain | `wiley2022crue` | 2,579 | 186 | 308 | 2,780 |
| Springer Nature | Spain | `sn2021crue` | 2,489 | 96 | 390 | 3,024 |
| Springer Nature | Poland | `sn2022pl` | 1,488 | 49 | 56 | 1,498 |
| Elsevier | Poland | `els2022pl` | 1,180 | 76 | 502 | 1,714 |

The same pattern, listed articles down by 70% or more and open access almost
unchanged or higher, appears in 20 pairs of publisher and country, against 2 to
4 in each year from 2022 to 2024. With the listed share of 2024 these pairs would
have about 20,000 more listed articles in 2025, and the total would be near 55%.

That these agreements were renewed is likely, but not confirmed here. For the
Portuguese ones a later record exists that starts in August 2025
(`sn2025fct`, `els2025fct`), so there the gap may be real.

```sql
-- issue 12: pairs of publisher and country that lose their listed articles in 2025
WITH hybrid AS (
  SELECT DISTINCT issn_l, pub_year FROM 'my_data/journal_year.parquet' WHERE oa_model = 'hybrid'
), listed AS (
  SELECT DISTINCT doi FROM read_parquet('my_data/agreement_articles/agreement_articles_202[45].parquet')
  WHERE author_role = 'first'
), countries AS (
  SELECT DISTINCT doi, country_code
  FROM read_parquet('my_data/article_first_authors/article_first_authors_202[45].parquet')
  WHERE country_code IS NOT NULL
), pairs AS (
  SELECT j.publisher, c.country_code,
    count(*) FILTER (a.pub_year = 2024 AND l.doi IS NOT NULL) AS listed_2024,
    count(*) FILTER (a.pub_year = 2025 AND l.doi IS NOT NULL) AS listed_2025,
    count(*) FILTER (a.pub_year = 2024 AND l.doi IS NULL) AS other_2024,
    count(*) FILTER (a.pub_year = 2025 AND l.doi IS NULL) AS other_2025
  FROM read_parquet('my_data/articles/articles_202[45].parquet') a
  JOIN hybrid USING (issn_l, pub_year)
  JOIN 'my_data/journals.parquet' j USING (issn_l)
  JOIN countries c USING (doi) LEFT JOIN listed l USING (doi)
  WHERE a.work_type IN ('article', 'review') AND a.is_oa_crossref
  GROUP BY ALL
)
SELECT * FROM pairs
WHERE listed_2024 >= 100 AND listed_2025 <= 0.3 * listed_2024
  AND listed_2025 + other_2025 >= 0.7 * (listed_2024 + other_2024)
ORDER BY listed_2024 DESC;
```

**Checked on 22 December 2026.** The current registry closes hardly any of these
gaps. For Italy and Springer Nature it has `sn2025crui` and `sn2026crui`, but the
JCT has no lists for them. For the others in the table it has no later record.

**Suggestion.**
What is still missing goes to the consortia or into
`data-raw/manual/`. Likely renewals without a record should not count as listed.

## 13. `wiley2023julac` lists Japanese institutions

- [ ] Fixed

JULAC is the consortium of the Hong Kong universities. The JCT list of its Wiley
agreement (2023 to 2025) names Japanese institutions, among them Tokyo, Kyoto and
Osaka. All 5,485 articles matched by first-author institution in 2025 have
authors in Japan. The dashboard therefore shows 43.9% eligible articles for Hong
Kong. With 14 corrected they no longer count there, but the articles of the Hong
Kong participants are still missing.

It is the only agreement with at least 100 articles in 2025 whose authors are
mostly in another country than the consortium. The Hong Kong participants have to
come from the registry or from JULAC.

## 14. Eligible articles by country of the consortium

- [x] Corrected in the code
- [x] The dashboard counts by the same rule since 22 December 2026, from
      `article_agreements` and `article_first_authors` (`site/R/data.R`)
- [ ] `site/R/figures.R` reads the new columns after the build, and
      `site/R/viewer.R` the new table `article_overview`

The match itself runs through the ROR IDs of the JCT lists and is right. Only the
dashboard summed the matches by the country of the consortium, because the
release has no table with both. The Australian consortium CAUL also covers New
Zealand, which therefore shows no eligible articles.

**Done.** `journal_year` and `journal_year_country` have `articles_eligible` and
`articles_oa_eligible`. By country, the matched first-author institution decides.
The new queries, run on the current release for 2025 (all publishers, `child`
matches approximated):

| Country | Articles | Eligible | Share |
|---|---:|---:|---:|
| New Zealand | 7,375 | 4,277 | 58.0% |
| Australia | 58,693 | 35,769 | 60.9% |
| Germany | 94,511 | 61,931 | 65.5% |
| Hong Kong (see 13) | 17,119 | 1,626 | 9.5% |

## 15. Journals listed under an old ISSN-L

- [x] Corrected in the code
- [x] Checked after the build: no table has a missing `oa_model`
- [ ] Decided for *ESAIM: M2AN* and *ZFW: Advances in Economic Geography*

Found on 22 December 2026, when the first build with articles from Crossref
stopped: `agreement_institution_year` had 45 rows without an `oa_model`.

The journal lists taken over from hoaddata name journals by ISSN-L. OpenAlex has
changed some of them since, for example *Nature Reviews Nephrology* from
`1759-5061` to `1745-8323`. The old numbers stayed in `journals`: 585 entries, 581
of them without an OA model, 570 there a second time under the new number.
As long as OpenAlex named the journal of an article, these entries had no
articles. With Crossref, 9 of them have.

The lists now go through the ISSN map. `journals` has 18,831 entries instead of
19,401, all with an OA model.

**To decide.** `data-raw/manual/oa_model.csv` marks two journals as fully open
under a number that is no longer an ISSN-L: `2804-7214` (now `0764-583X`,
*ESAIM: Mathematical Modelling and Numerical Analysis*) and `2748-1964` (now
`0044-3751`, *ZFW: Advances in Economic Geography*). Under the current numbers both
count as hybrid, as in the release of November. If they are fully open, change the numbers in the file, with
the year they changed.

## What the pipeline could do for the dashboard

Checked on 22 December 2026 against `site/R/figures.R` (74 seconds for
all tables) and the queries of the data viewer. In order of use:

1. **Eligible articles in the aggregates.** Done, see 14. After the build the
   dashboard no longer has to count matches separately and cap them at the total
   (`covered()`, `parts()`), and the overview and country charts no longer need
   the seven yearly files of `agreement_articles` (35 MB for all years).
2. **One table of institutions**: name, country, type and parent organisation per
   ROR ID. This solves 8 and 11, replaces `institution_names()`, and is the place
   for the KB coding (9).
3. **Articles by institution and year**: one aggregate per ROR ID, journal and
   year. For institutions the data viewer now reads two files of 40 and 44 MB per
   year.
4. **Consortium as a column of `agreements`**: one spelling, and the agreement
   that came before. `short_consortium()` and `registry-countries.csv` do this
   in the dashboard now.
5. **`publisher` and `oa_model` in `articles`**, which saves two joins in almost
   every query on single articles.

The build time of the dashboard is no reason for changes: the tables of all 30
publisher pages take about half a minute of the 74 seconds.

## Checked, probably not an error

**Springer Nature: CC BY and abstracts.** In its fully open access journals the
CC BY share falls from 99.7% in 2023 to 34.3% in 2025, and the share with an
abstract from 98% to 34%. The two belong together: articles under CC BY have an
abstract in Crossref (98%), articles under CC BY-NC-ND have none (0.1%). In all
its journals together, the latter grew from 795 in 2023 to 133,394 in 2025. This is what Crossref records.
I have not compared it with the publisher's pages.

```sql
-- checked: Springer Nature, abstracts by licence
SELECT a.pub_year, a.cc_license, count(*) AS articles,
  round(100 * avg(a.has_abstract::INT), 1) AS pct_with_abstract
FROM read_parquet('my_data/articles/articles_202[345].parquet') a
JOIN 'my_data/journals.parquet' j USING (issn_l)
WHERE j.publisher = 'Springer Nature' AND a.work_type IN ('article', 'review')
  AND a.cc_license IN ('CC BY', 'CC BY-NC-ND')
GROUP BY 1, 2 ORDER BY 2, 1;
```

**Göttingen: open access only in a repository.** In 2024 this applies to 18% of
the articles from the university and 24% from the medical centre. Other large
German institutions are between 2% and 8%. OpenAlex now lists both articles I
looked up as closed (`10.1016/j.apsoil.2024.105455`, `10.1055/s-0044-1784955`).
Please check again after the new build, before the dashboard shows this figure
per institution.

## After the build of 22 December 2026

Compared with the release of 18 November 2026: Crossref 2026/11 instead of
2026/09, the same OpenAlex snapshot. Research articles of publishers with a
hybrid portfolio, as on the dashboard:

| Year | Articles before | Articles now | Change | Open access before | Open access now |
|---|---:|---:|---:|---:|---:|
| 2023 | 2,291,496 | 2,295,013 | +0.2% | 33.5% | 33.2% |
| 2024 | 2,517,115 | 2,509,481 | -0.3% | 36.9% | 36.6% |
| 2025 | 2,770,821 | 2,739,132 | -1.1% | 39.5% | 39.6% |
| 2026 so far | 2,288,803 | 2,481,508 | +8.4% | 41.0% | 41.0% |

**Elsevier articles move to the following year.** The year now comes from
Crossref `issued`. For 17% to 20% of Elsevier's articles in each year from 2022
to 2025 it is one year later than in the last release. At Springer Nature,
Taylor and Francis and Wiley it is 2% or less. DEAL Elsevier shows the effect:

| Year | Articles before | Articles now | Open access before | Open access now |
|---|---:|---:|---:|---:|
| 2023 | 5,258 | 5,994 | 44.8% | 39.5% |
| 2024 | 16,542 | 16,541 | 79.9% | 72.7% |
| 2025 | 18,587 | 18,095 | 82.5% | 82.1% |
| 2026 so far | 13,796 | 17,200 | 83.8% | 84.8% |

In 2024, 2,835 of the articles were dated 2023 before, and 44.5% of them are open
access, compared with 78.5% of the others. Probably many were accepted before the
agreement started in September 2023. So the first full year of an Elsevier
agreement looks weaker than in the last release.

Decided on 23 December 2026: the year stays with Crossref for all publishers, as
in hoaddata, so that an article's year and the term of its agreement fit
together. The dashboard explains it on the pages about Elsevier and under "How it
works".

**Option for later, not planned: closer to the online date.** OpenAlex takes the
earliest publication date in the Crossref record (`issued`, published online or
in print, posted, approved). If the record states no online or posted date, the
day the DOI was registered stands in for it, "as for publishers that deposit only
a print date" ([OpenAlex, Dates](https://help.openalex.org/data/works/dates/)).
That probably explains the difference at Elsevier; I have not checked single
records. The same rule would work with Crossref alone: `created` if there is no
online date and it is earlier than `issued`. It would change `pub_year` and
`pub_date` in `articles.sql` and need a new build. Left as it is for now, so that
the figures stay comparable.

**Dates without a day.** 240,957 of the 3,036,902 research articles from 2025 are
dated 1 January, 83,874 of them at Elsevier, 40,710 at the Royal Society of
Chemistry and 40,288 at IEEE. Such an article misses an agreement that starts
later in the year. 82 agreements since 2019 start after January.

**Publisher names.** *AIMS Press* is now *American Institute of Mathematical
Sciences*. It has no page of its own on the dashboard.
