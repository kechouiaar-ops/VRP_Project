# Dashboard VRP : lit les résultats écrits par Python (data/results).
# Lancer :  R -e "shiny::runApp('shiny')"   (depuis la racine du projet)
# Les fichiers du dossier R/ sont chargés automatiquement par Shiny.
library(shiny)
library(bslib)

ui <- page_navbar(
  title = "VRP : six méthodes de résolution",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  nav_panel("Accueil", accueil_ui()),
  nav_panel("Datasets", datasets_ui("datasets")),
  nav_panel("Matrice de distance", matrice_ui("matrice")),
  nav_panel("Algorithmes", algorithmes_ui()),
  nav_panel("Comparaison", comparaison_ui("comparaison")),
  nav_panel("Performances", performances_ui("performances")),
  nav_panel("Scalability", scalability_ui("scalability")),
  nav_panel("Tournées", tournees_ui("tournees")),
  nav_panel("Résultats", resultats_ui("resultats")),
  nav_panel("À propos", apropos_ui())
)

server <- function(input, output, session) {
  datasets_server("datasets")
  matrice_server("matrice")
  comparaison_server("comparaison")
  performances_server("performances")
  scalability_server("scalability")
  tournees_server("tournees")
  resultats_server("resultats")
}

shinyApp(ui, server)
