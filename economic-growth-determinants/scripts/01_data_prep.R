# ==============================================================================
# 01_data_prep.R
# Téléchargement, nettoyage et préparation des données de la Banque mondiale (WDI)
# Année : 2022 | Échantillon : pays individuels (hors agrégats régionaux)
# ==============================================================================

library(WDI)
library(dplyr)
library(tidyr)
library(readr)

# 1. Définition des indicateurs WDI à télécharger ------------------------------
indicators <- c(
  gdp_pc     = "NY.GDP.PCAP.PP.KD", # PIB/hab en PPA (dollars constants)
  investment = "NE.GDI.FTOT.ZS",    # Formation brute de capital fixe (% du PIB)
  education  = "SE.TER.ENRR",       # Taux brut de scolarisation dans le supérieur (%)
  trade      = "NE.TRD.GNFS.ZS"     # Ouverture commerciale (% du PIB)
)

message("Téléchargement des données WDI (2022) depuis l'API de la Banque mondiale...")

wdi_raw <- WDI(
  country   = "all",
  indicator = indicators,
  start     = 2022,
  end       = 2022,
  extra     = TRUE
)

# 2. Filtrage des pays (exclusion des agrégats régionaux) et nettoyage des NA --
wdi_clean <- wdi_raw %>%
  filter(
    !is.na(region),
    region != "Aggregates",
    region != ""
  ) %>%
  select(
    iso2c,
    iso3c,
    country,
    region,
    income,
    year,
    gdp_pc,
    investment,
    education,
    trade
  ) %>%
  drop_na(gdp_pc, investment, education, trade) %>%
  filter(gdp_pc > 0) %>%
  mutate(
    log_gdp_pc = log(gdp_pc)
  ) %>%
  relocate(log_gdp_pc, .after = gdp_pc) %>%
  arrange(country)

# 3. Sauvegarde des données propres --------------------------------------------
dir.create("data", recursive = TRUE, showWarnings = FALSE)
output_path <- file.path("data", "wdi_clean.csv")

write_csv(wdi_clean, output_path)

# 4. Vérification rapide dans la console ---------------------------------------
message(sprintf(
  "Préparation terminée : %d pays conservés pour 2022. Fichier sauvegardé dans %s",
  nrow(wdi_clean),
  output_path
))

print(summary(select(wdi_clean, gdp_pc, log_gdp_pc, investment, education, trade)))
