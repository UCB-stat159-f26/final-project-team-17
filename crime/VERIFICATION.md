# Verification record -- December 9, 2026

## Executed checks

- `make check-data`: fixed compressed snapshot and decompressed CSV hashes match the manifest.
- `make test`: **15 test groups, 77 assertions, all passed**, with no code warnings.
- `make all`: all three executable Quarto analysis notebooks, the final report, and the contribution/reflection page rendered successfully in dependency order in the final committed-source check.
- `make verify-results`: independent Python standard-library recomputation agrees with **1,665 numeric cells in 10 R output tables**, with tolerance `1e-10`.
- Fresh-directory rebuild: copied the source and raw snapshot into a directory with **no processed cases, tables, figures or HTML**, then ran `make all`. **All 25 generated CSV files were byte-identical** to the original run. No processing/build warnings were found in the logs.
- The earlier dry-run check has now been supplemented by an actual, separate conda installation from `environment.yml` on macOS arm64. A source copy started without processed cases, tables, figures or HTML. Its R 4.5.3, Quarto 1.11.9 and Python 3.15.2 completed `make all`, including all 77 assertions, all four HTML documents, all ten figures and the 1,665-cell independent verification. R libraries came only from the new environment and an empty user library; user startup files were disabled.
- Cross-environment comparison checked 11,041 CSV cells. **24 of 25 CSV files were byte-identical** to the earlier R 4.5.0 run. The only differences were 29 trailing twelve-month means in `monthly_total.csv`, with maximum absolute difference `2e-13` in the saved decimal values (tolerance `1e-10`). All dates and case counts were unchanged. Independent recalculation of all 109 defined moving means also passed, and the first 11 entries remained missing.
- Fresh installation exposed two runtime issues: host PATH order could select system R, and the conda Quarto activation hook retained a build-machine DOM-library path. The Makefile now prioritizes the active environment and uses its `DENO_DOM_PLUGIN` path. No package files or machine-specific paths are patched. Conda activation is required for Quarto's packaged tool/resource layout. A final `make all` run passed with no executable overrides or manual PATH/DOM correction.
- All ten PNG figures were visually inspected. The rendered main report was opened in the browser: seven embedded report figures loaded, the table of contents worked, and the viewport had no horizontal overflow. The other three figures appear in the analysis notebooks.
- Small final prose/caption corrections were followed by a targeted report render; numerical code and results were unchanged.

## Scope of verification

These checks establish computational consistency for the frozen snapshot. They do not prove the provider's completeness, historical comparability, correctness of ZIP geography, or a causal pandemic effect. Report claims are limited accordingly.

## Portable check materials

- `tests/testthat/`: function-level edge-case and denominator checks.
- `tests/independent/recompute.py` and `compare.py`: separate implementation from the R analysis.
- `tables/independent_verification.json`: cross-language comparison outcome.
- `tables/clean_rebuild_verification.json`: regenerated CSV list.
- `tables/environment_solve_summary.json`: environment check scope.
- `tables/fresh_environment_verification.json`: actual clean-install build and cross-environment comparison, including the small floating-point differences.
- `tables/fresh_environment_session_info.txt`: R packages used in the new environment.
- `tests/independent/compare_rebuild.py`: checks CSV schemas, text/count equality, and numerical tolerance between two rebuilds. Changed integer counts and changed text labels were both confirmed to fail the comparison.

This additional validation covers macOS arm64. It does not establish that the final group repository runs on Linux or Binder.

## Final committed-source check

- Exported only committed files with `git archive` at `ca38c4b`, then removed all generated tables, figures and intermediates from that validation copy. No untracked source files or local Quarto installation were available to the build.
- The independent conda environment completed the build: **77 assertions, five HTML pages, ten PNG figures, and all 1,665 independently checked values passed**. All 25 CSV outputs were byte-identical to the previous run in the same fresh environment.
- A one-line correction at `537a163` changed the report's reflection link to its rendered HTML target. The report was rendered again, and local HTML parsing verified the link target, seven embedded figures, the approved assistance paragraph, and the final reflection wording.
- The reflection body preserves the student's submitted text except for the three explicitly approved corrections. The approved assistance paragraph is identical in the main report, README and assistance record.
- The final browser preview was unavailable because the browser policy blocks automatic `file://` navigation. Final checks used local HTML parsing; earlier figure/layout inspections remain recorded above.
- `tables/final_handoff_verification.json` records the tested source revisions and outcomes. Whole-team integration and Linux/Binder execution remain outside this module check.

## Historical local delivery state -- December 9, 2026

At the original module handoff, the Crime module was fully committed on local branch `yanghong-crime-analysis`. The source included the README, assistance record, main narrative and author contribution/reflection page. Commits preserved their actual timestamps and separated data, processing/tests, temporal analysis, spatial analysis, reproducibility, narrative, reflection, and the rendered-link correction. No remote push, PR, merge, website publication or changes to teammates' branches had been made at that checkpoint; group integration was deferred at that time. This is a historical delivery record, not a statement of the repository's current remote or integration state. Current integration notes are in [README.md](README.md#group-integration-notes).
