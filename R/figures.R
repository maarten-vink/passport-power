# figures.R — reproduces the four figures used in the Substack post
# "Why the US keeps slipping in the passport rankings — and what's really
# moving" (Maarten Vink, maartenpvink.substack.com).
#
# Run with the project root as the working directory (open the .Rproj or
# set with setwd()), or use Rscript R/figures.R from the repo root.
#
# Output goes to figures/.
#
# Required packages: here, readr, dplyr, tidyr, stringr, ggplot2, scales,
# fs, patchwork, ggrepel, countrycode.

library(here)
library(readr)
library(dplyr)
library(tidyr)
library(stringr)
library(ggplot2)
library(scales)
library(fs)
library(patchwork)
library(ggrepel)
library(countrycode)

dir_create(here("figures"))

# Shared theme across all four figures 
theme_post <- theme_minimal(base_size = 11) +
  theme(
    plot.title    = element_text(face = "bold", size = 13),
    plot.subtitle = element_text(colour = "grey30", size = 10,
                                 margin = margin(b = 8)),
    plot.caption  = element_text(colour = "grey40", size = 8, hjust = 0),
    panel.grid.minor = element_blank(),
    strip.text    = element_text(face = "bold")
  )

# ----------------------------------------------------------------- Inputs ---

henley <- read_csv(here("data", "henley_panel.csv"),
                   show_col_types = FALSE)
cu     <- read_csv(here("data", "common_universe_panel.csv"),
                   show_col_types = FALSE)

# ----------------------------------------------------------------- Figure 1 ---
# Henley rank and visa-free score, 2018–2026, for Singapore, US, UK and UAE.
# Two rows of facets: rank on top (reversed), score below. Y-axes shared
# within each row so magnitudes are directly comparable across countries.

fig1_data <- henley |>
  filter(iso3 %in% c("USA", "GBR", "SGP", "ARE")) |>
  select(snapshot_date, iso3, rank, score) |>
  pivot_longer(c(rank, score), names_to = "measure", values_to = "value") |>
  mutate(country = factor(iso3,
                          levels = c("SGP", "USA", "GBR", "ARE"),
                          labels = c("Singapore", "United States",
                                     "United Kingdom",
                                     "United Arab Emirates")))

base_layer <- function(d) {
  ggplot(d, aes(x = snapshot_date, y = value, group = iso3)) +
    geom_line(linewidth = 0.9, colour = "#1f4f7d") +
    geom_point(size = 1.8, colour = "#1f4f7d") +
    facet_wrap(~ country, nrow = 1, scales = "fixed") +
    scale_x_date(date_breaks = "2 years", date_labels = "%Y",
                 expand = expansion(mult = c(0.04, 0.06))) +
    theme_post +
    theme(panel.spacing = unit(1.1, "lines"))
}

p_rank <- base_layer(fig1_data |> filter(measure == "rank")) +
  scale_y_reverse(breaks = function(lims) { r <- pretty(lims); r[r >= 1] }) +
  labs(x = NULL, y = "Rank (1 = highest)")

p_score <- base_layer(fig1_data |> filter(measure == "score")) +
  labs(x = NULL, y = "Visa-free score (max 227)")

fig1 <- (p_rank + theme(strip.text = element_text(face = "bold"))) /
  (p_score + theme(strip.text = element_blank())) +
  plot_annotation(
    title    = "The trend behind the headlines: Singapore steady, UAE climbing, US and UK slipping",
    subtitle = "Henley Passport Index, 2018–2026. Top row: rank (1 = best). Bottom row: visa-free score.",
    caption  = "Source: Henley & Partners. Pre-2020 values retrieved from Internet Archive (Wayback Machine) snapshots of henleypassportindex.com; 2020 onward from Henley's quarterly PDF infographics."
  ) &
  theme(plot.title    = element_text(face = "bold", size = 13),
        plot.subtitle = element_text(colour = "grey30", size = 10),
        plot.caption  = element_text(colour = "grey40", size = 8, hjust = 0))

ggsave(here("figures", "fig1_trend.png"), fig1,
       width = 11, height = 7, dpi = 200)

# ----------------------------------------------------------------- Figure 2 ---
# 2020 → 2026 score and rank change dumbbell for the historic top tier
# plus the UAE, ordered by score change.

fig2_data <- henley |>
  filter(snapshot_date %in% as.Date(c("2020-10-09", "2026-05-05"))) |>
  select(snapshot_date, iso3, passport, rank, score) |>
  mutate(year = if_else(snapshot_date == as.Date("2020-10-09"),
                        "2020", "2026")) |>
  select(-snapshot_date) |>
  pivot_wider(names_from = year, values_from = c(rank, score)) |>
  filter(!is.na(rank_2020), !is.na(rank_2026)) |>
  mutate(d_score = score_2026 - score_2020,
         d_rank  = rank_2026 - rank_2020)

# Historic top 7 in 2020 (captures US and UK at rank 7) plus UAE.
top_iso <- union(
  fig2_data |> filter(rank_2020 <= 7) |> pull(iso3),
  "ARE"
)

fig2_top <- fig2_data |>
  filter(iso3 %in% top_iso) |>
  mutate(label = case_when(iso3 == "ARE" ~ "UAE",
                           iso3 == "USA" ~ "US",
                           iso3 == "GBR" ~ "UK",
                           iso3 == "KOR" ~ "S. Korea",
                           TRUE          ~ passport),
         direction = case_when(d_score > 0 ~ "Gained access",
                               d_score < 0 ~ "Lost access",
                               TRUE        ~ "Unchanged"))

p_score_dumb <- fig2_top |>
  mutate(label = forcats::fct_reorder(label, d_score)) |>
  ggplot(aes(y = label)) +
  geom_vline(xintercept = 0, colour = "grey70", linewidth = 0.3) +
  geom_segment(aes(x = score_2020, xend = score_2026, yend = label,
                   colour = direction),
               linewidth = 1.4, lineend = "round") +
  geom_point(aes(x = score_2020), colour = "grey55", size = 2.5) +
  geom_point(aes(x = score_2026, colour = direction), size = 2.5) +
  geom_text(aes(x = pmax(score_2020, score_2026) + 1.5,
                label = sprintf("%+d", d_score)),
            hjust = 0, size = 3, colour = "grey25") +
  scale_colour_manual(values = c("Gained access" = "#1f7a4f",
                                 "Lost access"   = "#b53636",
                                 "Unchanged"     = "grey50"),
                      name = NULL) +
  scale_x_continuous(expand = expansion(mult = c(0.02, 0.10))) +
  labs(x = "Visa-free score (2020 → 2026)", y = NULL,
       title = "Change in visa-free score") +
  theme_post + theme(legend.position = "none")

p_rank_dumb <- fig2_top |>
  mutate(label = forcats::fct_reorder(label, d_score)) |>
  ggplot(aes(y = label)) +
  geom_segment(aes(x = rank_2020, xend = rank_2026, yend = label,
                   colour = case_when(d_rank < 0 ~ "Gained access",
                                       d_rank > 0 ~ "Lost access",
                                       TRUE       ~ "Unchanged")),
               linewidth = 1.4, lineend = "round") +
  geom_point(aes(x = rank_2020), colour = "grey55", size = 2.5) +
  geom_point(aes(x = rank_2026,
                 colour = case_when(d_rank < 0 ~ "Gained access",
                                    d_rank > 0 ~ "Lost access",
                                    TRUE       ~ "Unchanged")),
             size = 2.5) +
  geom_text(aes(x = pmax(rank_2020, rank_2026) + 0.5,
                label = sprintf("%+d", d_rank)),
            hjust = 0, size = 3, colour = "grey25") +
  scale_x_reverse(expand = expansion(mult = c(0.10, 0.02))) +
  scale_colour_manual(values = c("Gained access" = "#1f7a4f",
                                 "Lost access"   = "#b53636",
                                 "Unchanged"     = "grey50"),
                      name = NULL) +
  labs(x = "Rank (1 = highest, 2020 → 2026)", y = NULL,
       title = "Change in rank") +
  theme_post +
  theme(axis.text.y = element_blank(),
        legend.position = "none")

fig2 <- (p_score_dumb | p_rank_dumb) +
  plot_annotation(
    title    = "The 2020 → 2026 rank changes: UAE's rise is the outlier; the US lost a bit more than its peers",
    subtitle = "Henley Passport Index, historic top tier plus UAE. Ordered by 2020→2026 score change. Open circle = 2020, filled circle = 2026.",
    caption  = "Source: Henley & Partners (Oct 2020 and May 2026 releases)."
  ) &
  theme(plot.title    = element_text(face = "bold", size = 13),
        plot.subtitle = element_text(colour = "grey30", size = 10),
        plot.caption  = element_text(colour = "grey40", size = 8, hjust = 0))

ggsave(here("figures", "fig2_decomposition.png"), fig2,
       width = 11, height = 7, dpi = 200)

# ----------------------------------------------------------------- Figure 3 ---
# Henley vs Arton-Capital ranks on the shared 199-destination universe.

highlight_iso <- c("USA", "GBR", "SGP", "ARE", "JPN", "DEU", "CHN")

fig3 <- ggplot(cu, aes(x = ac_rank, y = hp_rank)) +
  geom_abline(slope = 1, intercept = 0, colour = "grey75",
              linetype = "22") +
  geom_point(colour = "grey55", alpha = 0.55, size = 1.6) +
  geom_point(data = ~ filter(.x, passport_iso3 %in% highlight_iso),
             colour = "#1f4f7d", size = 2.5) +
  geom_text_repel(
    data = ~ filter(.x, passport_iso3 %in% highlight_iso),
    aes(label = case_when(passport_iso3 == "ARE" ~ "UAE",
                          passport_iso3 == "GBR" ~ "UK",
                          passport_iso3 == "USA" ~ "US",
                          TRUE ~ passport)),
    size = 3.4, fontface = "bold",
    box.padding = 0.4, segment.colour = "grey50"
  ) +
  scale_x_reverse(breaks = c(1, 25, 50, 75, 100, 125, 150, 175, 199),
                  limits = c(NA, 1)) +
  scale_y_reverse(breaks = c(1, 25, 50, 75, 100, 125, 150, 175, 199),
                  limits = c(NA, 1)) +
  coord_fixed() +
  labs(
    title    = "On a shared destination universe, the two indices agree",
    subtitle = "199 passports, May 2026. Spearman rank correlation = 0.998. Dashed line = identity.",
    x        = "Open-data (Arton) rank",
    y        = "Henley rank",
    caption  = "Sources: Henley & Partners; imorte / Arton Capital."
  ) +
  theme_post

ggsave(here("figures", "fig3_common_universe.png"), fig3,
       width = 8, height = 8, dpi = 200)

# ----------------------------------------------------------------- Figure 4 ---
# AC dyadic flips 2023-01-11 → 2026-02-17 for UAE, US, UK.
#
# The Arton Capital visa-policy data is read directly from its source
# repositories on GitHub (MIT-licensed) rather than redistributed here.
# This requires an internet connection when running the script.
#   - 2023-01-11 snapshot: ilyankou/passport-index-dataset. That repo is
#     archived, and the file lives in a permanent dated `legacy/` folder,
#     so the `master` URL is stable.
#   - 2026-02-17 snapshot: imorte/passport-index-data. That repo is active
#     and overwrites its current file on each update, so the URL is pinned
#     to the exact commit used in this analysis (9c59780).

ac_2023_url <- "https://raw.githubusercontent.com/ilyankou/passport-index-dataset/master/legacy/2023-01-11/passport-index-tidy-iso3.csv"
ac_2026_url <- "https://raw.githubusercontent.com/imorte/passport-index-data/9c59780dd0dbaefcbdfa0134d21cd99d0d547509/passport-index-tidy-iso3.csv"

read_ac <- function(path) {
  read_csv(path, show_col_types = FALSE) |>
    transmute(passport_iso3 = Passport,
              destination_iso3 = Destination,
              req = str_trim(Requirement))
}

ac_bin <- function(req) {
  if_else(req == "-1", NA_integer_,
    if_else(str_detect(req, "^[0-9]+$") |
            str_to_lower(req) %in% c("visa free","visa-free","visa on arrival",
                                       "visa-on-arrival","eta"),
            1L, 0L))
}

ac_2023 <- read_ac(ac_2023_url) |>
  mutate(score = ac_bin(req))
ac_2026 <- read_ac(ac_2026_url) |>
  mutate(score = ac_bin(req))

flips <- ac_2023 |>
  inner_join(ac_2026, by = c("passport_iso3", "destination_iso3"),
             suffix = c("_2023", "_2026")) |>
  filter(!is.na(score_2023), !is.na(score_2026),
         passport_iso3 %in% c("ARE", "USA", "GBR")) |>
  mutate(change = case_when(score_2023 == 0 & score_2026 == 1 ~ "Gained",
                            score_2023 == 1 & score_2026 == 0 ~ "Lost",
                            TRUE                              ~ "No change"))

changed_dest <- flips |>
  filter(change != "No change") |>
  pull(destination_iso3) |>
  unique()

fig4_data <- flips |>
  filter(destination_iso3 %in% changed_dest) |>
  mutate(
    destination_name = countrycode(destination_iso3, "iso3c",
                                   "country.name", warn = FALSE),
    destination_name = case_when(
      destination_iso3 == "KOR" ~ "South Korea",
      destination_iso3 == "PRK" ~ "North Korea",
      destination_iso3 == "USA" ~ "United States",
      destination_iso3 == "GBR" ~ "United Kingdom",
      destination_iso3 == "ARE" ~ "UAE",
      destination_iso3 == "CIV" ~ "Cote d'Ivoire",
      TRUE                       ~ destination_name
    ),
    passport_label = factor(passport_iso3,
                            levels = c("ARE", "USA", "GBR"),
                            labels = c("UAE", "United States",
                                       "United Kingdom"))
  )

sort_key <- fig4_data |>
  select(destination_iso3, destination_name, passport_iso3, change) |>
  pivot_wider(names_from = passport_iso3, values_from = change,
              values_fill = "No change") |>
  mutate(
    bucket = case_when(
      ARE == "Gained" & USA != "Gained" & GBR != "Gained" ~ "1. UAE-only gain",
      ARE == "Gained" &
        (USA == "Gained" | GBR == "Gained")              ~ "2. Shared gain",
      ARE == "Lost"   | USA == "Lost"   | GBR == "Lost"  ~ "3. Loss",
      TRUE                                                ~ "4. Other"
    ),
    n_gains  = (ARE == "Gained") + (USA == "Gained") + (GBR == "Gained"),
    n_losses = (ARE == "Lost")   + (USA == "Lost")   + (GBR == "Lost"),
    sort_score = case_when(
      bucket == "1. UAE-only gain" ~  3000 - n_gains,
      bucket == "2. Shared gain"   ~  2000 - n_gains * 10,
      bucket == "3. Loss" ~ 1000 - n_losses * 10,
      TRUE                                    ~ 0
    )
  ) |>
  arrange(sort_score)

fig4_data <- fig4_data |>
  mutate(destination_name = factor(destination_name,
                                   levels = sort_key$destination_name))

fig4 <- ggplot(fig4_data,
               aes(x = passport_label, y = destination_name, fill = change)) +
  geom_tile(colour = "white", linewidth = 0.6) +
  scale_fill_manual(values = c("Gained"    = "#1f7a4f",
                               "Lost"      = "#b53636",
                               "No change" = "grey92"),
                    name = NULL) +
  scale_x_discrete(position = "top") +
  labs(
    title    = "What UAE gained, what the US lost, what they share (2023 to 2026)",
    subtitle = "Each row is a destination whose visa-status changed for at least one of UAE, US or UK passports.",
    x        = NULL, y = NULL,
    caption  = "Source: imorte / Arton Capital, 2023-01-11 and 2026-02-17 snapshots. Each cell shows the status change in AC's coding only; the underlying cause (real policy change, AC reclassification, or correction of earlier coding) is not inferable from this dataset alone."
  ) +
  theme_post +
  theme(axis.text.y = element_text(size = 8),
        axis.text.x.top = element_text(size = 10, face = "bold"),
        panel.grid = element_blank(),
        legend.position = "top")

ggsave(here("figures", "fig4_uae_us_dyadic.png"), fig4,
       width = 9, height = 11, dpi = 200)

cat("Wrote:\n")
for (f in dir_ls(here("figures"), glob = "*.png")) {
  cat(" -", path_rel(f, here()), "\n")
}
