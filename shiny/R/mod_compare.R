choix_algos <- setNames(names(ALGO_LABELS), ALGO_LABELS)

comparaison_ui <- function(id) {
  ns <- NS(id)
  layout_sidebar(
    sidebar = sidebar(
      checkboxGroupInput(ns("instances"), "Datasets", MAIN_INSTANCES, selected = MAIN_INSTANCES),
      checkboxGroupInput(ns("algos"), "Méthodes", choix_algos, selected = names(ALGO_LABELS)),
      checkboxInput(ns("mini"), "Inclure les petites instances (preuves d'optimalité)", FALSE)),
    card(card_header("Tableau comparatif (moyennes sur les graines)"),
         DT::DTOutput(ns("table")))
  )
}

comparaison_server <- function(id) {
  moduleServer(id, function(input, output, session) {
    output$table <- DT::renderDT({
      s <- load_summary()
      wanted <- c(input$instances, if (isTRUE(input$mini)) grep("^mini", s$instance, value = TRUE))
      s <- s[s$instance %in% wanted & s$algorithme %in% input$algos, ]
      s$statut <- mapply(status_label, s$statut, s$algorithme)
      out <- s[, c("instance", "methode", "executions", "distance_moy", "distance_min",
                   "distance_max", "distance_ecart_type", "vehicules_moy", "temps_moy_s",
                   "memoire_moy_Mo", "gap_moy_pct", "statut")]
      names(out) <- c("Instance", "Méthode", "Exécutions", "Distance moy.", "Min", "Max",
                      "Écart-type", "Véhicules", "Temps (s)", "Mémoire (Mo)", "Gap (%)", "Statut")
      DT::datatable(out, rownames = FALSE, options = list(pageLength = 20, scrollX = TRUE))
    })
  })
}

performances_ui <- function(id) {
  ns <- NS(id)
  layout_sidebar(
    sidebar = sidebar(
      selectInput(ns("metric"), "Indicateur", METRICS),
      checkboxInput(ns("log"), "Échelle logarithmique", TRUE),
      helpText("Les barres de gap du MILP sont très hautes : c'est sa limite réelle, pas une erreur.")),
    card(plotly::plotlyOutput(ns("bars"), height = "520px"))
  )
}

performances_server <- function(id) {
  moduleServer(id, function(input, output, session) {
    output$bars <- plotly::renderPlotly({
      s <- load_summary()
      s <- s[s$instance %in% MAIN_INSTANCES, ]
      s$valeur <- s[[input$metric]]
      validate(need(any(!is.na(s$valeur)), "Pas de valeur pour cet indicateur."))
      p <- plotly::plot_ly(s, x = ~methode, y = ~valeur, color = ~instance, type = "bar",
                           text = ~paste0(instance, "<br>", methode, "<br>", valeur),
                           hoverinfo = "text")
      plotly::layout(p, barmode = "group",
                     xaxis = list(title = ""),
                     yaxis = list(title = names(METRICS)[METRICS == input$metric],
                                  type = if (isTRUE(input$log)) "log" else "linear"))
    })
  })
}

scalability_ui <- function(id) {
  ns <- NS(id)
  layout_sidebar(
    sidebar = sidebar(
      selectInput(ns("metric"), "Indicateur", METRICS, selected = "temps_moy_s"),
      checkboxInput(ns("log"), "Échelle logarithmique", TRUE),
      helpText("Attention : les deux instances n'ont pas les mêmes règles de demande ;",
               "l'évolution mélange effet de taille et effet de structure.")),
    card(plotly::plotlyOutput(ns("lines"), height = "460px")),
    card(card_header("Rapport 1 001 points / 501 points"), tableOutput(ns("ratio")))
  )
}

scalability_server <- function(id) {
  moduleServer(id, function(input, output, session) {
    main <- reactive({
      s <- load_summary()
      s[s$instance %in% MAIN_INSTANCES, ]
    })
    output$lines <- plotly::renderPlotly({
      s <- main(); s$valeur <- s[[input$metric]]
      validate(need(any(!is.na(s$valeur)), "Pas de valeur pour cet indicateur."))
      p <- plotly::plot_ly(s, x = ~points, y = ~valeur, color = ~methode,
                           type = "scatter", mode = "lines+markers")
      plotly::layout(p, xaxis = list(title = "Nombre de points", tickvals = c(501, 1001)),
                     yaxis = list(title = names(METRICS)[METRICS == input$metric],
                                  type = if (isTRUE(input$log)) "log" else "linear"))
    })
    output$ratio <- renderTable({
      s <- main()
      a <- s[s$instance == "X501", ]; b <- s[s$instance == "X-n1001-k43", ]
      m <- merge(a, b, by = "algorithme", suffixes = c("_501", "_1001"))
      data.frame(Méthode = ALGO_LABELS[m$algorithme],
                 `Temps` = round(m$temps_moy_s_1001 / m$temps_moy_s_501, 2),
                 `Mémoire` = round(m$memoire_moy_Mo_1001 / m$memoire_moy_Mo_501, 2),
                 `Distance` = round(m$distance_moy_1001 / m$distance_moy_501, 2),
                 check.names = FALSE)
    })
  })
}
