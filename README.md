# Passport power — data and code for the Substack post

Companion repository for **"Why the US keeps slipping in the passport
rankings — and what's really moving"** by Maarten Vink
([maartenpvink.substack.com](https://maartenpvink.substack.com)).

The repository contains the minimum material required to reproduce
the four figures in the post.

## What is here

```
repo/
├── README.md
├── passport-power.Rproj
├── R/
│   └── figures.R              # one script, produces all four figures
├── data/
│   ├── henley_panel.csv               # Henley Passport Index, 2018–2026
│   ├── common_universe_panel.csv      # HP vs AC on shared 199-destination universe, May 2026
│   └── henley_extras.csv              # the 28 HP-only destinations, enumerated
└── figures/
    ├── fig1_trend.png
    ├── fig2_decomposition.png
    ├── fig3_common_universe.png
    └── fig4_uae_us_dyadic.png
```

The Arton Capital visa-policy data used in Figure 4 is **not** stored in
this repository. It is read directly from its source repositories on
GitHub at runtime (see "Where the data come from" below), so an internet
connection is required to reproduce Figure 4.

## Reproducing the figures

Open `passport-power.Rproj` in RStudio and run `R/figures.R`, or
from the command line:

```sh
Rscript R/figures.R
```

The script writes the four PNGs back into `figures/`. An internet
connection is needed (Figure 4 pulls the Arton Capital data from
GitHub).

R package dependencies: `here`, `readr`, `dplyr`, `tidyr`,
`stringr`, `ggplot2`, `scales`, `fs`, `patchwork`, `ggrepel`,
`countrycode`.

## Where the data come from

### `henley_panel.csv` — Henley Passport Index aggregate scores and ranks

Twelve quarterly snapshots between January 2018 and May 2026 for all
199 passports Henley covers. Columns: `snapshot_date`, `iso3`,
`passport`, `passport_raw`, `rank`, `score`, `source`, `source_file`.

Pre-2020 values were reconstructed from
[Wayback Machine](https://web.archive.org/) snapshots of
`henleypassportindex.com`, which embed the per-passport ranking as
JSON inside the page. 2020 onward was extracted from Henley's
quarterly PDF infographics, downloaded from
[henleyglobal.com/passport-index](https://www.henleyglobal.com/passport-index/ranking).

### `common_universe_panel.csv` — Henley vs Arton Capital, shared universe

Per-passport scores and ranks for both indices, recomputed on a
common 199-destination universe (Henley's 28 "additional
destinations" excluded). May 2026 snapshot.

Built from Henley's per-passport visa-list PDFs (one per passport,
downloaded from
`cdn.henleyglobal.com/storage/app/media/HPI/{ISO2}_visa_free.pdf`
and `{ISO2}_visa_required.pdf`) and from the Arton Capital dyadic
data (see below). Recomputing each passport's Henley score from
the parsed PDFs reproduces Henley's published score exactly for all
199 passports — see the
[methodology section of the post](https://maartenpvink.substack.com)
for details.

### `henley_extras.csv` — the 28 HP-extra destinations

Henley's destination universe of 227 contains the 199
passport-issuing jurisdictions plus 28 "additional destinations
which are primarily overseas territories or special administrative
regions" (per Henley's
[FAQ](https://www.henleyglobal.com/passport-index/faq)). Henley
does not publish the list of which 28; this file enumerates them
via set-difference with Arton Capital's 199-destination universe.

### Arton Capital dyadic snapshots (read from GitHub, not stored here)

Figure 4 uses two per-(passport, destination) visa-requirement
snapshots from the Passport Index by Arton Capital
([passportindex.org](https://www.passportindex.org)). These are
**not** redistributed in this repository; `R/figures.R` reads them
directly from their MIT-licensed source repositories on GitHub:

- **2023-01-11 snapshot** — from
  [ilyankou/passport-index-dataset](https://github.com/ilyankou/passport-index-dataset),
  `legacy/2023-01-11/passport-index-tidy-iso3.csv`. That repository
  is archived and the file sits in a permanent dated folder, so the
  `master` URL is stable.
- **2026-02-17 snapshot** — from
  [imorte/passport-index-data](https://github.com/imorte/passport-index-data),
  `passport-index-tidy-iso3.csv`. That repository is active and
  overwrites its current file on each update, so `figures.R` pins the
  URL to the exact commit used here (`9c59780`) for reproducibility.

Columns in each file: `Passport`, `Destination`, `Requirement`. The
`Requirement` field uses Arton's classification (`visa free`,
`visa on arrival`, `eta`, `e-visa`, `visa required`, `no admission`,
or a numeric number of visa-free days). `-1` marks
passport-equals-destination.

## Data citations

Please cite the post and the upstream sources:

- Vink, M. P. (2026). *Why the US keeps slipping in the passport
  rankings — and what's really moving.* Substack post.
  [maartenpvink.substack.com](https://maartenpvink.substack.com).
- Henley & Partners. *Henley Passport Index.*
  [henleyglobal.com/passport-index](https://www.henleyglobal.com/passport-index).
- Arton Capital. *Passport Index.*
  [passportindex.org](https://www.passportindex.org).
  Redistributed under MIT by Ilya Ilyankou and Robin Beaumont
  ([ilyankou/passport-index-dataset](https://github.com/ilyankou/passport-index-dataset),
  [imorte/passport-index-data](https://github.com/imorte/passport-index-data)).

## Licence

The derived data stored in `data/` (the Henley panel, the
common-universe panel, and the enumerated extras list) is derived
from Henley & Partners' published aggregate ranking figures and is
provided here solely to reproduce the figures in an academic
methodology critique. Henley & Partners is the original source of
the Henley Passport Index; these compiled figures are reproduced
under fair-dealing / fair-use principles for criticism, review and
research, with attribution. This repository is not affiliated with
or endorsed by Henley & Partners.

The Arton Capital visa-policy data (Figure 4) is MIT-licensed at
source and is read at runtime from the `ilyankou` / `imorte`
repositories rather than redistributed here.

Please cite all upstream sources when re-using.

## Note on tools

The R code for extracting, cleaning and visualising the data in this
repository was developed with the assistance of a large language model
(Anthropic's Claude), used as a coding and data-wrangling assistant.
All source data, code, and figures were reviewed and verified by the
author, who is solely responsible for the analysis, interpretation,
and any errors.
