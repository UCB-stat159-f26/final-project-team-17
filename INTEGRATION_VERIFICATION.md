# First integration verification

Verified on December 10, 2026 (America/Los_Angeles), on macOS arm64.

## Source and environment

The full rebuild used a clean source export of commit `0b63779ffb1a526607e0f9ec95b5f264075117b5`, with a newly created conda environment from the root `environment.yml`. It did not reuse the separate Crime environment. The installed runtimes were R 4.5.3, Python 3.12.16, Quarto 1.11.9 and GNU Make 4.4.1; testthat was 3.2.3 and pandas was 2.3.3.

Before running `make all`, the export's generated CSV summaries, processed data, figures, rendered HTML and caches were removed. The fixed raw snapshots and source documents were retained. The build used an empty user R library, disabled user R startup files and `LC_ALL=en_US.UTF-8`. All module stages completed with exit status zero.

Subsequent merges through `e952747` retain the GitHub merge history for PRs #1–#4 and the members' merge-only branch updates. Relative to the fully tested source, the only file difference at that revision is deduplication of `.gitignore` rules. No analysis, report, environment or build code changed. This verification record and its evidence files were added afterward.

## Results

| Check | Observed result |
|---|---|
| Calls function tests | 78 passing assertions; no failures, warnings or skipped tests |
| Crime function tests | 15 test groups, 77 passing assertions |
| Crime independent Python calculation | 1,665 numeric cells in 10 CSVs matched within `1e-10` |
| Collision tests and execution | R tests, including weekday locale handling, passed; computational notebook executed |
| Stops function tests and execution | 8 tests passed; all three notebooks executed |
| Combined website | 17 HTML pages generated; all 219 checked local file references resolved |

The website check covers local `href`, `src`, `srcset`, `poster` and object-data references. It does not verify fragment anchors, external URLs, hosted deployment or visual appearance in every browser.

The rebuilt results were also checked against the member analyses:

- Calls: all 14 summary CSVs matched the original branch's parsed values exactly.
- Crime: all 25 analysis CSVs matched the original branch within `1e-10`; the largest floating-point difference was approximately `1.14e-13`.
- Collisions: five summary tables matched an independent calculation from Jiayi's raw snapshot and original analysis definitions. Those tables were introduced for integration, so this comparison does not claim they existed as committed CSVs on the original branch.
- Stops: all nine processed CSVs matched the original branch within `1e-10`. The only numerical difference was at the final floating-point digits of the very small chi-square p-value.

The comparisons use these original analysis revisions: Calls `a2bcbe4`, Collisions `92382b1`, Crime `f8770ec`, and Stops `ad210fe`. The subsequent Calls and Stops branch merges did not change their analysis content.

Evidence is saved in [workflow/verification/](workflow/verification/): the build log and table comparison records. These records document this run; they are not a promise that every operating system or hosted service has been tested.

## Remaining submission work

The first integration establishes a shared reproducible local build. The group still needs to confirm contribution descriptions, supply Xiaoyang's and Sheldon's reflections, finalize members' AI disclosures and repository-wide licensing, review the integration PR, and test the final website and Binder deployment. The README tracks these items explicitly.
