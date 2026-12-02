# ==============================================================================
# 02_analysis.R
# Estimation MCO, diagnostics économétriques (VIF, Breusch-Pagan, erreurs-types
# robustes HC3) et génération de graphiques ggplot2
# ==============================================================================

library(readr)
library(dplyr)
library(tidyr)
library(ggplot2)
library(car)
library(lmtest)
library(sandwich)

# 1. Chargement des données préparées ------------------------------------------
data_path <- file.path("data", "wdi_clean.csv")

if (!file.exists(data_path)) {
  stop(
    "Le fichier 'data/wdi_clean.csv' est introuvable. ",
    "Veuillez d'abord exécuter 'scripts/01_data_prep.R'."
  )
}

wdi_clean <- read_csv(data_path, show_col_types = FALSE)

cat("=== Aperçu de l'échantillon ===\n")
cat(sprintf("Nombre d'observations (pays) : %d\n\n", nrow(wdi_clean)))

# 2. Estimation de la régression par MCO ---------------------------------------
# Modèle : log(PIB/hab) = b0 + b1*Investissement + b2*Education + b3*Ouverture + u
model_ols <- lm(log_gdp_pc ~ investment + education + trade, data = wdi_clean)

cat("=== Résultats de la régression MCO (standard) ===\n")
print(summary(model_ols))

# 3. Diagnostic de multicolinéarité : VIF --------------------------------------
cat("\n=== Facteurs d'inflation de la variance (car::vif) ===\n")
vif_values <- car::vif(model_ols)
print(vif_values)

# 4. Diagnostic d'hétéroscédasticité : test de Breusch-Pagan -------------------
cat("\n=== Test d'hétéroscédasticité de Breusch-Pagan (lmtest::bptest) ===\n")
bp_test <- lmtest::bptest(model_ols)
print(bp_test)

# 5. Inférence avec écarts-types robustes à l'hétéroscédasticité (HC3) ---------
cat("\n=== Estimation avec écarts-types robustes HC3 (sandwich::vcovHC) ===\n")
vcov_robust <- sandwich::vcovHC(model_ols, type = "HC3")
robust_coeftest <- lmtest::coeftest(model_ols, vcov. = vcov_robust)
print(robust_coeftest)

# Comparaison synthétique des écarts-types MCO vs robustes HC3
se_comparison <- data.frame(
  variable    = names(coef(model_ols)),
  estimate    = unname(coef(model_ols)),
  se_ols      = unname(sqrt(diag(vcov(model_ols)))),
  se_hc3      = unname(sqrt(diag(vcov_robust))),
  p_value_ols = unname(summary(model_ols)$coefficients[, "Pr(>|t|)"]),
  p_value_hc3 = unname(robust_coeftest[, "Pr(>|t|)"])
)

cat("\n=== Comparaison des écarts-types (MCO vs HC3) ===\n")
print(se_comparison, row.names = FALSE, digits = 4)

# 6. Création et sauvegarde des graphiques ggplot2 dans output/ ----------------
dir.create("output", recursive = TRUE, showWarnings = FALSE)

fmt_fr <- function(x, digits = 2) {
  formatC(x, format = "f", digits = digits, decimal.mark = ",")
}

region_labels <- c(
  "East Asia & Pacific"                               = "Asie de l'Est et Pacifique",
  "Europe & Central Asia"                             = "Europe et Asie centrale",
  "Latin America & Caribbean"                         = "Amérique latine et Caraïbes",
  "Middle East, North Africa, Afghanistan & Pakistan" = "MENA, Afghanistan et Pakistan",
  "North America"                                     = "Amérique du Nord",
  "South Asia"                                        = "Asie du Sud",
  "Sub-Saharan Africa"                                = "Afrique subsaharienne"
)

region_palette <- c(
  "Asie de l'Est et Pacifique"    = "#0072B2",
  "Europe et Asie centrale"       = "#E69F00",
  "Amérique latine et Caraïbes"   = "#009E73",
  "MENA, Afghanistan et Pakistan" = "#56B4E9",
  "Amérique du Nord"              = "#D55E00",
  "Asie du Sud"                   = "#CC79A7",
  "Afrique subsaharienne"         = "#7C3AED"
)

wdi_plot <- wdi_clean %>%
  mutate(
    region_fr = factor(
      dplyr::recode(region, !!!region_labels),
      levels = unname(region_labels)
    )
  )

theme_econometrics <- theme_minimal(base_size = 11.5) +
  theme(
    plot.title          = element_text(face = "bold", size = 14, color = "#111827", margin = margin(b = 4)),
    plot.subtitle       = element_text(size = 10.5, color = "#4B5563", margin = margin(b = 12)),
    plot.caption        = element_text(size = 9, color = "#6B7280", hjust = 0, margin = margin(t = 10)),
    plot.title.position = "plot",
    plot.caption.position = "plot",
    axis.title          = element_text(face = "bold", size = 10.5, color = "#1F2937"),
    axis.text           = element_text(size = 9.5, color = "#374151"),
    panel.grid.major    = element_line(color = "#E5E7EB", linewidth = 0.45),
    panel.grid.minor    = element_blank(),
    strip.background    = element_rect(fill = "#F3F4F6", color = NA),
    strip.text          = element_text(face = "bold", size = 10.5, color = "#111827", margin = margin(t = 6, b = 6)),
    legend.position     = "bottom",
    legend.title        = element_text(face = "bold", size = 10, color = "#1F2937"),
    legend.text         = element_text(size = 9.5, color = "#374151"),
    legend.margin       = margin(t = 6),
    plot.margin         = margin(16, 18, 14, 16)
  )

# Graphique 1 : Relation entre log(PIB/hab) et chacun des trois déterminants
plot_data_long <- wdi_plot %>%
  select(country, region_fr, log_gdp_pc, investment, education, trade) %>%
  pivot_longer(
    cols      = c(investment, education, trade),
    names_to  = "determinant",
    values_to = "value"
  ) %>%
  mutate(
    determinant = factor(
      determinant,
      levels = c("investment", "education", "trade"),
      labels = c(
        "Investissement (% du PIB)",
        "Éducation supérieure (% brut)",
        "Ouverture commerciale (% du PIB)"
      )
    )
  )

p_determinants <- ggplot(plot_data_long, aes(x = value, y = log_gdp_pc)) +
  geom_smooth(
    method    = "lm",
    formula   = y ~ x,
    se        = TRUE,
    level     = 0.95,
    color     = "#111827",
    fill      = "#64748B",
    alpha     = 0.22,
    linewidth = 0.9
  ) +
  geom_point(
    aes(fill = region_fr),
    shape  = 21,
    color  = "white",
    stroke = 0.45,
    size   = 2.9,
    alpha  = 0.88
  ) +
  scale_fill_manual(values = region_palette, drop = FALSE) +
  facet_wrap(~ determinant, scales = "free_x", ncol = 3) +
  labs(
    title    = "Déterminants du niveau de PIB par habitant dans le monde (2022)",
    subtitle = sprintf(
      "Relations bivariées avec droites de régression linéaire et intervalles de confiance à 95 %% (N = %d pays, R² MCO = %s)",
      nrow(wdi_clean),
      fmt_fr(summary(model_ols)$r.squared, 4)
    ),
    x        = "Valeur de l'indicateur",
    y        = "log(PIB par habitant, PPA constants)",
    fill     = "Région",
    caption  = "Source : Banque mondiale (WDI, 2022), hors agrégats régionaux. Bandes grisées : intervalles de confiance à 95 %."
  ) +
  guides(
    fill = guide_legend(
      nrow = 2,
      byrow = TRUE,
      override.aes = list(size = 3.8, alpha = 1)
    )
  ) +
  theme_econometrics +
  theme(panel.spacing = unit(1.2, "lines"))

plot1_path <- file.path("output", "01_determinants_vs_log_gdp.png")
ggsave(
  filename = plot1_path,
  plot     = p_determinants,
  width    = 12.5,
  height   = 6,
  dpi      = 300,
  bg       = "white"
)

# Graphique 2 : Diagnostic des résidus MCO (résidus vs valeurs prédites)
diag_data <- wdi_plot %>%
  mutate(
    fitted_values = fitted(model_ols),
    residuals     = residuals(model_ols)
  )

outliers_diag <- diag_data %>%
  slice_max(order_by = abs(residuals), n = 3)

p_residuals <- ggplot(diag_data, aes(x = fitted_values, y = residuals)) +
  geom_hline(
    yintercept = 0,
    linetype   = "dashed",
    color      = "#DC2626",
    linewidth  = 0.75
  ) +
  geom_smooth(
    method    = "loess",
    formula   = y ~ x,
    se        = TRUE,
    level     = 0.95,
    color     = "#1D4ED8",
    fill      = "#60A5FA",
    alpha     = 0.22,
    linewidth = 0.95
  ) +
  geom_point(
    aes(fill = region_fr),
    shape  = 21,
    color  = "white",
    stroke = 0.45,
    size   = 3.1,
    alpha  = 0.88
  ) +
  geom_text(
    data        = outliers_diag,
    aes(
      label = country,
      vjust = ifelse(residuals > 0, -0.9, 1.55)
    ),
    size        = 3.1,
    color       = "#374151",
    fontface    = "italic",
    show.legend = FALSE
  ) +
  scale_fill_manual(values = region_palette, drop = FALSE) +
  scale_y_continuous(expand = expansion(mult = c(0.11, 0.12))) +
  labs(
    title    = "Diagnostic MCO : résidus en fonction des valeurs prédites",
    subtitle = sprintf(
      "Test de Breusch-Pagan : BP = %s (p = %s) — courbe LOESS avec intervalle de confiance à 95 %%",
      fmt_fr(unname(bp_test$statistic), 2),
      fmt_fr(bp_test$p.value, 4)
    ),
    x        = "Valeurs prédites de log(PIB par habitant)",
    y        = "Résidus MCO",
    fill     = "Région",
    caption  = "Source : Banque mondiale (WDI, 2022). Ligne rouge pointillée : résidu nul. Zone bleue : IC à 95 % du lissage LOESS."
  ) +
  guides(
    fill = guide_legend(
      nrow = 2,
      byrow = TRUE,
      override.aes = list(size = 3.8, alpha = 1)
    )
  ) +
  theme_econometrics

plot2_path <- file.path("output", "02_residuals_vs_fitted.png")
ggsave(
  filename = plot2_path,
  plot     = p_residuals,
  width    = 9.5,
  height   = 6,
  dpi      = 300,
  bg       = "white"
)

message(sprintf("Graphiques sauvegardés dans : %s et %s", plot1_path, plot2_path))
