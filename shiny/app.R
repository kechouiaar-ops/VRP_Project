# Dashboard VRP : lit les résultats écrits par Python (data/results).
# Lancer :  R -e "shiny::runApp('shiny')"   (depuis la racine du projet)
# Les fichiers du dossier R/ sont chargés automatiquement par Shiny.
library(shiny)
library(bslib)

brand <- div(
  class = "brand-lockup",
  span(class = "brand-mark", icon("route")),
  span(
    class = "brand-copy",
    span(class = "brand-name", "RouteLab"),
    span(class = "brand-caption", "VRP ANALYTICS")
  )
)

ui <- page_navbar(
  title = brand,
  id = "main_nav",
  header = tags$head(
    tags$meta(name = "theme-color", content = "#f4f7fb"),
    tags$link(rel = "stylesheet", type = "text/css", href = "app.css")
  ),
  nav_panel("Vue d’ensemble", value = "overview", icon = icon("house"), accueil_ui()),
  nav_menu(
    "Données",
    icon = icon("database"),
    nav_panel("Jeux de données", icon = icon("location-dot"), datasets_ui("datasets")),
    nav_panel("Matrice de distance", icon = icon("border-all"), matrice_ui("matrice"))
  ),
  nav_menu(
    "Analyses",
    icon = icon("chart-line"),
    nav_panel("Comparaison", icon = icon("scale-balanced"), comparaison_ui("comparaison")),
    nav_panel("Performances", icon = icon("chart-column"), performances_ui("performances")),
    nav_panel("Scalabilité", icon = icon("arrow-trend-up"), scalability_ui("scalability"))
  ),
  nav_menu(
    "Méthodes & solutions",
    icon = icon("route"),
    nav_panel("Algorithmes", icon = icon("gears"), algorithmes_ui()),
    nav_panel("Tournées", icon = icon("map-location-dot"), tournees_ui("tournees")),
    nav_panel("Résultats", icon = icon("table-list"), resultats_ui("resultats"))
  ),
  nav_panel("À propos", icon = icon("circle-info"), apropos_ui()),
  theme = bs_theme(
    version = 5,
    primary = "#2563eb",
    secondary = "#64748b",
    success = "#0f9f78",
    info = "#0284c7",
    warning = "#d97706",
    danger = "#dc2626",
    bg = "#f4f7fb",
    fg = "#172033"
  ),
  navbar_options = navbar_options(underline = FALSE),
  padding = "1.5rem",
  lang = "fr"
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
