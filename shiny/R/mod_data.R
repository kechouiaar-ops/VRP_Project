datasets_ui <- function(id) {
  ns <- NS(id)
  layout_sidebar(
    sidebar = sidebar(
      selectInput(ns("instance"), "Dataset", MAIN_INSTANCES),
      helpText("X501 = X-n502-k39 sans son dernier client. X-n1001-k43 = fichier original.")),
    card(card_header("Contrôles qualité"), tableOutput(ns("quality"))),
    card(card_header("Clients (taille du point = demande ; carré rouge = dépôt)"),
         plotOutput(ns("map"), height = "480px"))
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
      plot(cl$x, cl$y, cex = 0.4 + cl$demande / 6, pch = 19, col = "#2c3e5088",
           xlab = "x", ylab = "y", asp = 1)
      points(d$x[1], d$y[1], pch = 15, cex = 2, col = "red")
    })
  })
}

matrice_ui <- function(id) {
  ns <- NS(id)
  layout_sidebar(
    sidebar = sidebar(
      selectInput(ns("instance"), "Dataset", MAIN_INSTANCES),
      sliderInput(ns("n"), "Points affichés (les n premiers)", min = 10, max = 1001,
                  value = 100, step = 10),
      helpText("d(i,j) = sqrt((xi-xj)² + (yi-yj)²), arrondie à l'entier.",
               "La matrice est recalculée ici à partir des coordonnées.")),
    card(card_header("Temps de construction et mémoire (mesurés par Python)"),
         tableOutput(ns("stats"))),
    card(card_header("Heatmap"), plotOutput(ns("heat"), height = "520px"))
  )
}

matrice_server <- function(id) {
  moduleServer(id, function(input, output, session) {
    output$stats <- renderTable({
      m <- read_results_csv("matrices.csv")
      m[m$instance %in% MAIN_INSTANCES, ]
    })
    output$heat <- renderPlot({
      d <- load_instance(input$instance)
      n <- min(input$n, nrow(d))
      xy <- as.matrix(d[seq_len(n), c("x", "y")])
      m <- floor(as.matrix(dist(xy)) + 0.5)
      image(seq_len(n), seq_len(n), m[, n:1], col = hcl.colors(50, "viridis"),
            xlab = "point i", ylab = "point j (inversé)")
    })
  })
}
