tournees_ui <- function(id) {
  ns <- NS(id)
  div(
    class = "page-content",
    page_heading(
      "SOLUTIONS",
      "Explorer les tournées",
      "Visualisez les itinéraires d’une instance et inspectez les tournées d’une méthode."
    ),
    layout_sidebar(
      sidebar = sidebar(
        selectInput(ns("instance"), "Instance", MAIN_INSTANCES),
        selectizeInput(
          ns("algos"), "Méthodes à comparer",
          choix_algos, selected = c("clarke_wright", "tabou"), multiple = TRUE
        ),
        helpText("Seules les tournées concordant avec resultats.csv sont affichées comme courantes."),
        selectInput(ns("route"), "Tournée à détailler", "Aucune")
      ),
      card(
        card_header("Carte des itinéraires"),
        card_body(plotOutput(ns("plot"), height = "560px"))
      ),
      card(
        card_header("Archives non incluses dans les résultats courants"),
        card_body(DT::DTOutput(ns("history")))
      ),
      card(
        card_header("Tournées de la première méthode"),
        card_body(DT::DTOutput(ns("routes")))
      ),
      card(
        card_header("Ordre de visite"),
        card_body(textOutput(ns("order")))
      )
    )
  )
}

tournees_server <- function(id) {
  moduleServer(id, function(input, output, session) {
    sols <- reactive({
      req(input$algos)
      setNames(lapply(input$algos, function(a) load_best_routes(input$instance, a)), input$algos)
    })
    observe({
      s <- sols()[[1]]
      n <- if (is.null(s)) 0 else length(s$routes)
      updateSelectInput(session, "route", choices = c("Aucune", seq_len(n)))
    })
    output$plot <- renderPlot({
      d <- load_instance(input$instance)
      s <- sols()
      op <- par(
        mfrow = c(ceiling(length(s) / 2), min(2, length(s))),
        mar = c(3, 3, 3, 1), col.axis = "#64748b", col.lab = "#52617b"
      )
      on.exit(par(op))
      for (a in names(s)) {
        sol <- s[[a]]
        if (is.null(sol)) {
          plot.new()
          title(paste(ALGO_LABELS[[a]], ": aucune tournée courante"))
          next
        }
        plot(
          d$x, d$y, pch = 21, cex = 0.42, bg = "#c5d3e4", col = "#ffffff",
          asp = 1, xlab = "X", ylab = "Y", panel.first = grid(col = "#edf1f7")
        )
        cols <- hcl.colors(length(sol$routes), "Dark 3")
        for (k in seq_along(sol$routes)) {
          idx <- c(1, unlist(sol$routes[[k]]) + 1, 1)          # +1 : l'indice 0 est le dépôt
          lwd <- if (identical(input$route, as.character(k))) 3 else 0.8
          lines(d$x[idx], d$y[idx], col = cols[k], lwd = lwd)
        }
        points(d$x[1], d$y[1], pch = 23, cex = 1.5, bg = "#f59e0b", col = "#ffffff", lwd = 1.5)
        title(sprintf("%s : %.0f (%d véhicules)\n%s — %s",
                      ALGO_LABELS[[a]], sol$distance, length(sol$routes),
                      status_label(sol$statut, a), sol$provenance),
              cex.main = 0.88, col.main = "#334155")
      }
    })
    output$history <- DT::renderDT({
      history <- historical_routes(input$instance)
      validate(need(nrow(history) > 0, "Aucun fichier historique pour cette instance."))
      DT::datatable(history, rownames = FALSE, options = list(pageLength = 5, scrollX = TRUE))
    })
    output$routes <- DT::renderDT({
      sol <- sols()[[1]]
      validate(need(!is.null(sol), "Aucune solution réalisable pour cette méthode."))
      df <- data.frame(Tournée = seq_along(sol$routes),
                       Clients = vapply(sol$routes, length, 1L),
                       Distance = round(unlist(sol$distances_tournees), 1),
                       Provenance = sol$provenance)
      DT::datatable(df, rownames = FALSE, options = list(pageLength = 10))
    })
    output$order <- renderText({
      sol <- sols()[[1]]
      req(sol, input$route != "Aucune")
      paste("Dépôt ->", paste(unlist(sol$routes[[as.integer(input$route)]]), collapse = " -> "), "-> Dépôt")
    })
  })
}

resultats_ui <- function(id) {
  ns <- NS(id)
  div(
    class = "page-content",
    page_heading(
      "SOLUTIONS",
      "Résultats détaillés",
      "Consultez les exécutions enregistrées, leurs statuts et leurs indicateurs de performance."
    ),
    layout_sidebar(
      sidebar = sidebar(selectInput(ns("instance"), "Instance", MAIN_INSTANCES)),
      uiOutput(ns("cards")),
      card(
        card_header("Historique des exécutions"),
        card_body(DT::DTOutput(ns("runs")))
      )
    )
  )
}

resultats_server <- function(id) {
  moduleServer(id, function(input, output, session) {
    runs <- reactive({
      r <- load_runs()
      r[r$instance == input$instance, ]
    })
    output$cards <- renderUI({
      r <- runs(); ok <- r[r$realisable %in% c(TRUE, "True"), ]
      validate(need(nrow(ok) > 0, "Aucune solution réalisable."))
      b <- ok[which.min(ok$distance), ]
      ref <- suppressWarnings(as.numeric(b$reference))
      layout_columns(
        value_box("Meilleure distance trouvée", format(b$distance, big.mark = " "),
                  p(ALGO_LABELS[[b$algorithme]])),
        value_box("Statut", status_label(b$statut, b$algorithme),
                  p("Seul « Optimale prouvée » est une preuve.")),
        value_box("Référence externe", if (is.na(ref)) "aucune" else format(ref, big.mark = " "),
                  p("Meilleure solution connue, optimalité non prouvée")),
        value_box("Gap de la meilleure", if (is.na(ref)) "n/a" else sprintf("%.2f %%", 100 * (b$distance - ref) / ref))
      )
    })
    output$runs <- DT::renderDT({
      r <- runs()
      r$statut <- mapply(status_label, r$statut, r$algorithme)
      DT::datatable(r[, c("algorithme", "graine", "statut", "realisable", "distance", "vehicules",
                          "temps_s", "memoire_pic_Mo", "gap_reference_pct", "machine")],
                    rownames = FALSE, options = list(pageLength = 15, scrollX = TRUE))
    })
  })
}
