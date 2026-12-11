# Patterns in Berkeley Police Records

STAT 159/259 Final Project — Team 17: Xiaoyang Yan, Jiayi Wu, Yanghong Liu and Sheldon Yuan.

This project examines the timing, composition and spatial concentration of records from the [Berkeley Police Transparency Hub](https://bpd-transparency-initiative-berkeleypd.hub.arcgis.com/search). Four modules keep their own observation units and analysis windows. The shared report connects their findings without adding them into a single event count or treating descriptive associations as causal effects.

[![Launch Binder](https://mybinder.org/badge_logo.svg)](https://mybinder.org/v2/gh/UCB-stat159-f26/final-project-team-17/main)

The Binder link targets `main`. Hosted Binder launch and GitHub Pages deployment still require final verification after the integrated version reaches that branch. The presence of this badge is not a claim that either service has been tested successfully.

## Questions and scope

| Module / member | Questions | Unit and window |
|---|---|---|
| Calls for Service — Xiaoyang Yan | How does call volume vary by hour? How does call-type composition differ between day and night? | Call records, January 2021–October 2026. The hourly profile excludes daylight-saving transition dates. |
| Collisions — Jiayi Wu | How do collision counts vary by weekday? How do patterns vary by month and year? | Retained collision records, 2011–2025; calendar-day adjustment for pooled monthly comparisons. |
| Crime — Yanghong Liu | How do selected case volume and composition change across periods? Do prominent locations persist? | Unique case numbers, 2016–2025. Temporal analysis uses 27 labels; spatial analysis uses eight theft/burglary/vehicle-theft labels and reported ZIP attributes. |
| Stops — Sheldon Yuan | How do reasons differ by perceived race/ethnicity? When do stops occur? | Person-stop observations for reasons and distinct stop IDs for timing, January 1, 2024–May 26, 2026. |

A call is not a confirmed crime; a statute row is not a separate case; a person-stop observation is not necessarily a unique resident; and a collision count is not risk per vehicle. ZIP shares and stop-reason shares have different denominators. The project does not establish a pandemic effect or infer discrimination from stop-reason association alone. The module reports explain selection, missingness and data-provider limitations.

## Install the common environment

Prerequisites: Git, a working conda installation and GNU Make. Run the following from the repository root:

```bash
git clone https://github.com/UCB-stat159-f26/final-project-team-17.git
cd final-project-team-17
make env
conda activate stat159-team17
```

`make env` creates or updates the environment declared in `environment.yml`. The shared specification includes R 4.5 and its analysis/testing packages, Python 3.12 and the Stops dependencies, Quarto 1.11, Jupyter and Make. Activate this environment before invoking build commands so all modules use the intended runtimes. A first environment installation needs network access; the analyses use the fixed source snapshots included in the repository rather than silently downloading new data.

If working on the local integration branch before it is merged, use that checkout instead of expecting the same content on `main`.

## Test, rebuild and read

Inside the activated environment, from the repository root:

```bash
make test   # run the four modules' function tests
make all    # run tests, execute the modules, build the website and check site links
make clean  # remove generated website/rendering output; retain source data, results and code
```

`make all` runs the tests, regenerates each module’s results, builds the website and checks its links. It renders the shared report after the saved results are available. For module-specific commands and interpretation, use the module documentation and Makefiles.

The first clean rebuild passed in a newly created common environment: all four modules executed, 17 HTML pages were generated, and 219 local references resolved. See [the integration verification record](INTEGRATION_VERIFICATION.md) for the tested revision, result comparisons and limits of these checks.

`make clean` removes `_site/`, Quarto caches, and the rendered report directories for Collisions, Crime and Stops. It retains raw snapshots, source documents, summary tables and figures.

The generated website is in `_site/`; its entry page is `_site/index.html`. For a local read-only preview after building:

```bash
python -m http.server 8000 --directory _site
```

Open `http://localhost:8000` and stop the server with Ctrl-C when finished. Serving an existing build does not rerun the analysis.

The main report, `index.qmd`, only reads saved results and figures and makes small display selections. It does not download data, process raw records, or repeat the main calculations. `about.qmd` collects contribution descriptions and the personal reflections supplied so far.

## Structure and website integration

```text
index.qmd                 shared main narrative
about.qmd                 team contributions and reflections
_quarto.yml               website navigation, render order and resources
environment.yml           common R / Python / Quarto environment
Makefile                  shared environment, test, build and clean commands
calls/                    source data, R functions, tests, four analysis pages,
                          saved results and figures
collision/                source data, R functions, tests, notebook, report,
                          summary tables and figures
crime/                    fixed source snapshot, explicit category mapping,
                          R functions/tests, audit and analysis notebooks,
                          saved tables/figures, report and reflection
stops/                    source data, Python functions/tests, processing scripts,
                          notebooks, processed summaries and figures
_site/                    generated combined website
```

The website retains the Calls branch’s existing page organization and display settings, and adds navigation to the other three modules. Each module keeps its own analysis documents and outputs.

Typical detailed outputs are:

- Calls: `calls/analysis/calls_01_clean.qmd` through `calls_04_robustness.qmd`.
- Collisions: `collision/reports/jiayi-analysis-notebook.html` and `collision/reports/final_report_collision_analysis.html`.
- Crime: `crime/reports/final_report_crime_analysis.html`, with audit/time/space pages under `crime/reports/analysis/`.
- Stops: rendered notebooks under `stops/reports/notebooks/`.

These HTML paths exist after their build stages. Fixed snapshots, inclusion rules and module summaries are the evidence for the report's numbers; do not manually edit generated summary tables to change a result. Preserve random seeds used by the Calls resampling procedures.

## Collaboration and review

Individual work is developed on member branches. Merge those branches into the integration branch, review the combined build, and use a pull request to bring the integrated result into `main`. Preserve the branch/commit history so contributions and integration changes remain traceable. Avoid rewriting member history or force-pushing over collaborators' work.

The shared files need coordinated ownership: changes to the root Makefile, environment, Quarto navigation, overall report or About page affect every module. Review these changes together, verify that each author's outputs remain reproducible, and check that relative links work in `_site/` as well as in the source checkout.

## Attribution and license scope

The existing Crime module has its own licensing statement:

- `crime/LICENSE-CODE` applies MIT terms to Crime module code.
- The Crime README offers its original report prose and generated figures under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), with attribution to Yanghong Liu.
- BPD source data retain the provider's terms and notices; the project does not relicense them.

Those statements do **not** automatically license teammates' modules or newly combined material. The group still needs to agree on and add explicit repository-wide license terms, including the intended scope for code, original writing, figures and provider data. Retain existing module attributions when doing so.

## Items to finish before submission

- All members review and agree to the contribution descriptions in `about.qmd`.
- Xiaoyang Yan and Sheldon Yuan add their own personal reflections; the current About page identifies those gaps rather than inventing reflections.
- Finalize group-level AI documentation from the members' actual disclosures. Preserve the already approved Crime wording; the combined record still needs team review.
- Agree on repository-wide license scope without extending the existing Crime license to others' work without agreement.
- Review the integration pull request and confirm the final `main` revision contains all four modules and shared files.
- Verify GitHub Pages deployment, website navigation and resource links, then record the working public URL.
- Launch the Binder badge against the final `main` revision and verify notebook execution there. Local macOS validation is not a substitute for that hosted check.

Course expectations are described in the [Project 3 instructions](https://stat159.berkeley.edu/fall-2026/hws/proj03/proj03.html). The goal is an interpretable analysis with a reproducible path from fixed data to the published report.
