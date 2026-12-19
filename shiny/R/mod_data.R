datasets_ui <- function(id) {
  ns <- NS(id)
  div(
    class = "page-content",
    page_heading(
      "DONNÉES",
      "Jeux de données",
      "Parcourez les instances utilisées pour évaluer les méthodes et vérifiez leurs caractéristiques."
    ),
    layout_sidebar(
      sidebar = sidebar(
        selectInput(ns("instance"), "Instance", MAIN_INSTANCES),
        helpText("X501 = X-n502-k39 sans son dernier client. X-n1001-k43 = fichier original.")
      ),
      card(card_header("Contrôles qualité"), tableOutput(ns("quality"))),
      card(
        card_header("Répartition des clients"),
        card_body(
          p(class = "text-secondary", "Taille du point proportionnelle à la demande ; carré rouge : dépôt."),
          plotOutput(ns("map"), height = "440px")
        )
      )
    )
  )
}

datasets_server <- function(id) {
  moduleServer(id, function(input, output, session) {
    output$quality <- renderTable({
      q <- read_results_csv("qualite_donnees.csv")
      q <- q[q$instance == input$instance, , drop = FALSE]
      data.frame(Indicateur = names(q), Valeur = as.character(unlist(q[1, ])))
    })
    output$map <- renderPlot({
      d <- load_instance(input$instance)
      cl <- d[-1, ]
      op <- par(mar = c(4, 4, 1, 1), col.axis = "#64748b", col.lab = "#52617b")
      on.exit(par(op))
      plot(
        cl$x, cl$y, cex = 0.4 + cl$demande / 6, pch = 21,
        col = "#ffffff", bg = "#5684d8", lwd = 0.6,
        xlab = "Coordonnée X", ylab = "Coordonnée Y", asp = 1,
        panel.first = grid(col = "#edf1f7")
      )
      points(d$x[1], d$y[1], pch = 23, cex = 1.8, bg = "#f59e0b", col = "#ffffff", lwd = 1.5)
    })
  })
}

matrice_ui <- function(id) {
  ns <- NS(id)
  div(
    class = "page-content",
    page_heading(
      "DONNÉES",
      "Matrice de distance",
      "Explorez les distances euclidiennes entre les points d’une instance."
    ),
    layout_sidebar(
      sidebar = sidebar(
        selectInput(ns("instance"), "Instance", MAIN_INSTANCES),
        sliderInput(
          ns("n"), "Nombre de points affichés",
          min = 10, max = 1001, value = 100, step = 10
        ),
        helpText(
          "d(i,j) = sqrt((xi-xj)² + (yi-yj)²), arrondie à l'entier. ",
          "La matrice est recalculée ici à partir des coordonnées."
        )
      ),
      card(
        card_header("Temps de construction et mémoire"),
        card_body(
          p(class = "text-secondary", "Mesures enregistrées pendant le calcul Python."),
          tableOutput(ns("stats"))
        )
      ),
      card(
        card_header("Carte thermique des distances"),
        plotOutput(ns("heat"), height = "480px")
      )
    )
  )
}

matrice_server <- function(id) {
  moduleServer(id, function(input, output, session) {
    output$stats <- renderTable({
      m <- read_results_csv("matrices.csv")
      m$machine <- if ("machine" %in% names(m)) {
        as.character(m$machine)
      } else {
        rep("Non renseignée dans matrices.csv", nrow(m))
      }
      m[m$instance %in% MAIN_INSTANCES, ]
    })
    output$heat <- renderPlot({
      d <- load_instance(input$instance)
      n <- min(input$n, nrow(d))
      xy <- as.matrix(d[seq_len(n), c("x", "y")])
      m <- floor(as.matrix(dist(xy)) + 0.5)
      op <- par(mar = c(4, 4, 1, 1), col.axis = "#64748b", col.lab = "#52617b")
      on.exit(par(op))
      image(
        seq_len(n), seq_len(n), m[, n:1],
        col = grDevices::colorRampPalette(c("#eff6ff", "#38bdf8", "#174178"))(60),
        xlab = "Point i", ylab = "Point j"
      )
    })
  })
}
