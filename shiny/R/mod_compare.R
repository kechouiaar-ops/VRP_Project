choix_algos <- setNames(names(ALGO_LABELS), ALGO_LABELS)

comparaison_ui <- function(id) {
  ns <- NS(id)
  div(
    class = "page-content",
    page_heading(
      "ANALYSES",
      "Comparer les méthodes",
      "Filtrez les instances et les algorithmes pour comparer la qualité des solutions et leur coût de calcul."
    ),
    layout_sidebar(
      sidebar = sidebar(
        checkboxGroupInput(
          ns("instances"), "Instances", COMPARISON_INSTANCES, selected = MAIN_INSTANCES
        ),
        checkboxGroupInput(ns("algos"), "Méthodes", choix_algos, selected = names(ALGO_LABELS)),
        checkboxInput(ns("mini"), "Inclure les petites instances", FALSE),
        helpText("Les petites instances servent à vérifier les méthodes exactes.")
      ),
      card(
        card_header("Synthèse comparative"),
        uiOutput(ns("machine_warning")),
        card_body(DT::DTOutput(ns("table")))
      )
    )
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
                   "memoire_moy_Mo", "gap_moy_pct", "machine", "statut")]
      names(out) <- c("Instance", "Méthode", "Exécutions", "Distance moy.", "Min", "Max",
                      "Écart-type", "Véhicules", "Temps (s)", "Mémoire (Mo)", "Gap (%)",
                      "Machine(s)", "Statut")
      DT::datatable(out, rownames = FALSE, options = list(pageLength = 20, scrollX = TRUE))
    })
    output$machine_warning <- renderUI({
      s <- load_summary()
      wanted <- c(input$instances, if (isTRUE(input$mini)) grep("^mini", s$instance, value = TRUE))
      s <- s[s$instance %in% wanted & s$algorithme %in% input$algos, ]
      warning <- machine_comparison_warning(s)
      if (is.null(warning)) return(NULL)
      div(class = "alert alert-warning", warning)
    })
  })
}

performances_ui <- function(id) {
  ns <- NS(id)
  div(
    class = "page-content",
    page_heading(
      "ANALYSES",
      "Performances",
      "Comparez les indicateurs clés des méthodes sur les deux instances principales."
    ),
    layout_sidebar(
      sidebar = sidebar(
        selectInput(ns("metric"), "Indicateur", METRICS),
        checkboxInput(ns("log"), "Échelle logarithmique", TRUE),
        helpText("L’échelle logarithmique facilite la comparaison des valeurs très différentes.")
      ),
      card(
        card_header("Comparaison des performances"),
        uiOutput(ns("machine_warning")),
        card_body(plotly::plotlyOutput(ns("bars"), height = "470px"))
      )
    )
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
                           colors = c("#2563eb", "#18b6a4"),
                           text = ~paste0(instance, "<br>", methode, "<br>", valeur,
                                          "<br>", machine),
                           hoverinfo = "text")
      plotly::layout(p, barmode = "group",
                     font = list(family = "Inter, sans-serif", color = "#52617b"),
                     paper_bgcolor = "rgba(0,0,0,0)", plot_bgcolor = "rgba(0,0,0,0)",
                     margin = list(l = 68, r = 20, b = 72, t = 34),
                     xaxis = list(title = "", showgrid = FALSE, zeroline = FALSE),
                     yaxis = list(title = names(METRICS)[METRICS == input$metric],
                                  type = if (isTRUE(input$log)) "log" else "linear",
                                  gridcolor = "#e8edf5", zeroline = FALSE),
                     legend = list(orientation = "h", x = 0, y = 1.16))
    })
    output$machine_warning <- renderUI({
      s <- load_summary()
      wanted <- c(input$instances, if (isTRUE(input$mini)) grep("^mini", s$instance, value = TRUE))
      s <- s[s$instance %in% wanted & s$algorithme %in% input$algos, ]
      warning <- machine_comparison_warning(s)
      if (is.null(warning)) return(NULL)
      div(class = "alert alert-warning", warning)
    })
  })
}

scalability_ui <- function(id) {
  ns <- NS(id)
  div(
    class = "page-content",
    page_heading(
      "ANALYSES",
      "Scalabilité",
      "Observez l’évolution des indicateurs entre les instances de 501 et 1 001 points."
    ),
    layout_sidebar(
      sidebar = sidebar(
        selectInput(ns("metric"), "Indicateur", METRICS, selected = "temps_moy_s"),
        checkboxInput(ns("log"), "Échelle logarithmique", TRUE),
        helpText(
          "Les deux instances ont des règles de demande différentes ; ",
          "l’écart reflète la taille et la structure."
        )
      ),
      card(
        card_header("Évolution selon la taille de l’instance"),
        uiOutput(ns("machine_warning")),
        card_body(plotly::plotlyOutput(ns("lines"), height = "420px"))
      ),
      card(
        card_header("Rapport entre 1 001 et 501 points"),
        card_body(tableOutput(ns("ratio")))
      )
    )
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
                           colors = c("#2563eb", "#18b6a4", "#f59e0b", "#8b5cf6", "#e05a75", "#64748b"),
                           type = "scatter", mode = "lines+markers",
                           text = ~paste(instance, methode, valeur, machine, sep = "<br>"),
                           hoverinfo = "text")
      plotly::layout(
        p,
        font = list(family = "Inter, sans-serif", color = "#52617b"),
        paper_bgcolor = "rgba(0,0,0,0)", plot_bgcolor = "rgba(0,0,0,0)",
        margin = list(l = 68, r = 20, b = 60, t = 34),
        xaxis = list(title = "Nombre de points", tickvals = c(501, 1001),
                     gridcolor = "#e8edf5", zeroline = FALSE),
                     yaxis = list(title = names(METRICS)[METRICS == input$metric],
                                  type = if (isTRUE(input$log)) "log" else "linear",
                                  gridcolor = "#e8edf5", zeroline = FALSE),
        legend = list(orientation = "h", x = 0, y = 1.2)
      )
    })
    output$ratio <- renderTable({
      s <- main()
      a <- s[s$instance == "X501", ]; b <- s[s$instance == "X-n1001-k43", ]
      m <- merge(a, b, by = "algorithme", suffixes = c("_501", "_1001"))
      data.frame(Méthode = ALGO_LABELS[m$algorithme],
                 `Machine (501)` = m$machine_501,
                 `Machine (1 001)` = m$machine_1001,
                 `Temps` = round(m$temps_moy_s_1001 / m$temps_moy_s_501, 2),
                 `Mémoire` = round(m$memoire_moy_Mo_1001 / m$memoire_moy_Mo_501, 2),
                 `Distance` = round(m$distance_moy_1001 / m$distance_moy_501, 2),
                 check.names = FALSE)
    })
    output$machine_warning <- renderUI({
      warning <- machine_comparison_warning(main())
      if (is.null(warning)) return(NULL)
      div(class = "alert alert-warning", warning)
    })
  })
}
