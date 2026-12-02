# Déterminants de la croissance économique (WDI 2022)

Projet d'économétrie appliquée en R analysant les déterminants transversaux du niveau de PIB par habitant en 2022 à partir des indicateurs de la Banque mondiale (*World Development Indicators*, WDI).

## Spécification du modèle

Le modèle estimé par moindres carrés ordinaires (MCO) relie le logarithme du PIB par habitant en parité de pouvoir d'achat (PPA) à trois facteurs structurels :

$$\ln(\text{PIB/hab}_i) = \beta_0 + \beta_1\,\text{Investissement}_i + \beta_2\,\text{Éducation}_i + \beta_3\,\text{Ouverture}_i + \varepsilon_i$$

### Variables utilisées (source : Banque mondiale, année 2022)

| Variable dans le dataset | Code WDI | Description |
| :--- | :--- | :--- |
| `gdp_pc` (`log_gdp_pc`) | `NY.GDP.PCAP.PP.KD` | PIB par habitant en PPA (dollars internationaux constants), transformé en logarithme naturel |
| `investment` | `NE.GDI.FTOT.ZS` | Formation brute de capital fixe (% du PIB) |
| `education` | `SE.TER.ENRR` | Taux brut de scolarisation dans l'enseignement supérieur (%) |
| `trade` | `NE.TRD.GNFS.ZS` | Ouverture commerciale : échanges de biens et services (% du PIB) |

Les agrégats régionaux et de groupes de revenu (`region == "Aggregates"`) sont exclus afin de ne conserver que les pays individuels disposant d'observations complètes sur les quatre indicateurs ($N = 113$ pays).

## Principaux résultats empiriques (2022)

L'estimation MCO sur les **$N = 113$ pays** explique environ **60 %** de la variance transversale du logarithme du PIB par habitant ($R^2 = 0{,}6004$, $R^2$ ajusté $= 0{,}5894$, $F(3, 109) = 54{,}60$, $p < 2{,}2 \times 10^{-16}$, erreur standard résiduelle $= 0{,}6053$).

| Variable | Coefficient ($\hat{\beta}$) | Effet approximatif | ET MCO | ET robuste (HC3) | $p$-valeur (HC3) | Significativité |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| Constante | $8{,}4998$ | — | $0{,}2744$ | $0{,}2756$ | $< 0{,}001$ | `***` |
| **Éducation supérieure** (`education`) | **$+0{,}0199$** | **$+1{,}99\,\%$** / pt | $0{,}0020$ | $0{,}0030$ | $2{,}18 \times 10^{-9}$ | `***` |
| **Ouverture commerciale** (`trade`) | **$+0{,}0043$** | **$+0{,}43\,\%$** / pt | $0{,}0008$ | $0{,}0012$ | $5{,}07 \times 10^{-4}$ | `***` |
| **Investissement** (`investment`) | $-0{,}0033$ | $-0{,}33\,\%$ / pt | $0{,}0086$ | $0{,}0085$ | $0{,}6964$ | Non significatif |

*Lecture (modèle log-niveau) : un point de pourcentage supplémentaire du taux brut de scolarisation dans le supérieur est associé, toutes choses égales par ailleurs, à un PIB par habitant supérieur d'environ $+1{,}99\,\%^{***}$ ; un point de pourcentage supplémentaire d'ouverture commerciale est associé à un PIB par habitant supérieur d'environ $+0{,}43\,\%^{***}$. L'investissement courant (% du PIB) n'apparaît pas statistiquement significatif ($p = 0{,}7011$ en MCO ; $p = 0{,}6964$ en HC3). Seuils : `***` $p < 0{,}001$.*

### Diagnostics économétriques

- **Multicolinéarité (`car::vif`)** : tous les VIF sont autour de **$1{,}06$** (`investment` $= 1{,}058$, `education` $= 1{,}068$, `trade` $= 1{,}066$), bien en deçà des seuils usuels ($5$ ou $10$) — aucune multicolinéarité problématique entre les variables explicatives.
- **Homoscédasticité (`lmtest::bptest`)** : le test de Breusch-Pagan donne $BP = 1{,}3478$ ($df = 3$, **$p = 0{,}7178$**). On ne rejette pas l'hypothèse nulle d'homoscédasticité.
- **Robustesse HC3 (`sandwich::vcovHC`)** : les écarts-types robustes HC3 confirment intégralement les conclusions des MCO standards : l'éducation supérieure et l'ouverture commerciale demeurent hautement significatives ($p < 0{,}001$), tandis que l'investissement reste non significatif.

## Visualisations

### 1. Relations bivariées entre déterminants et PIB par habitant

![Déterminants du niveau de PIB par habitant dans le monde (2022)](output/01_determinants_vs_log_gdp.png)

### 2. Diagnostic MCO : résidus en fonction des valeurs prédites

![Diagnostic MCO : résidus en fonction des valeurs prédites](output/02_residuals_vs_fitted.png)

## Limites méthodologiques : endogénéité et Doubles Moindres Carrés (DMC)

Les coefficients estimés par MCO en coupe transversale mesurent des **corrélations conditionnelles** et ne doivent pas être interprétés comme des effets causaux stricts en raison de plusieurs sources d'endogénéité :

1. **Causalité inverse (simultanéité)** : un PIB par habitant élevé facilite le financement public et privé de l'enseignement supérieur et favorise l'insertion dans le commerce international, au moins autant que ces facteurs soutiennent le niveau de richesse.
2. **Biais de variables omises** : des déterminants structurels absents du modèle (qualité des institutions, géographie, dotations en ressources naturelles, progrès technique, capital humain qualitatif) sont vraisemblablement corrélés à la fois aux régresseurs et au revenu par habitant.
3. **Effet de coupe transversale sur l'investissement** : la formation brute de capital fixe mesurée sur une seule année (2022) reflète imparfaitement le stock de capital physique accumulé sur longue période ; des économies en rattrapage peuvent afficher des taux d'investissement très élevés tout en ayant encore un PIB par habitant modeste, ce qui explique la non-significativité de `investment` dans cette coupe instantanée.

**Pistes d'identification causale** : pour corriger l'endogénéité, une extension naturelle consiste à recourir aux **Doubles Moindres Carrés (DMC / 2SLS)** à l'aide de variables instrumentales exogènes (par exemple des instruments géographiques à la Frankel & Romer pour l'ouverture commerciale, ou des réformes éducatives / instruments historiques pour la scolarisation), ainsi qu'à des **données de panel** (effets fixes pays et années, ou estimateurs GMM dynamiques) pour contrôler l'hétérogénéité inobservée constante dans le temps.

## Structure du projet

```text
economic-growth-determinants/
├── data/
│   └── wdi_clean.csv                   # Données WDI 2022 nettoyées (113 pays)
├── output/
│   ├── 01_determinants_vs_log_gdp.png  # Nuages de points facettés avec tendances linéaires (IC 95 %)
│   └── 02_residuals_vs_fitted.png      # Graphique diagnostique des résidus MCO (LOESS, IC 95 %)
├── scripts/
│   ├── 01_data_prep.R                  # Téléchargement WDI, filtrage, nettoyage et export CSV
│   └── 02_analysis.R                   # Régression MCO, VIF, Breusch-Pagan, HC3 et graphiques
└── README.md
```

## Prérequis et installation des packages R

Exécuter la commande suivante dans R pour installer les packages requis :

```r
install.packages(c(
  "WDI",
  "dplyr",
  "tidyr",
  "readr",
  "ggplot2",
  "car",
  "lmtest",
  "sandwich"
))
```

## Exécution

Depuis la racine du projet :

```bash
Rscript scripts/01_data_prep.R
Rscript scripts/02_analysis.R
```

Ou directement depuis R / RStudio :

```r
source("scripts/01_data_prep.R")
source("scripts/02_analysis.R")
```
