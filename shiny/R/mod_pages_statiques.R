page_heading <- function(eyebrow, title, description = NULL) {
  div(
    class = "page-heading",
    span(class = "page-eyebrow", eyebrow),
    h1(class = "page-title", title),
    if (!is.null(description)) p(class = "page-description", description)
  )
}

feature_card <- function(icon_name, title, text) {
  div(
    class = "feature-card",
    div(class = "feature-icon", icon(icon_name)),
    div(h3(title), p(text))
  )
}

accueil_ui <- function() {
  div(
    class = "page-content home-page",
    div(
      class = "hero-panel",
      div(
        class = "hero-copy",
        span(class = "hero-eyebrow", icon("chart-line"), "Tableau de bord d’optimisation"),
        h1(class = "hero-title", "Des tournées plus intelligentes. Des décisions plus claires."),
        p(
          class = "hero-description",
          "Explorez les stratégies de résolution du CVRP et comparez leurs résultats, ",
          "de la qualité des tournées à leur coût de calcul."
        ),
        div(
          class = "hero-chips",
          span(class = "hero-chip", icon("diagram-project"), "6 méthodes"),
          span(class = "hero-chip", icon("location-dot"), "2 instances principales"),
          span(class = "hero-chip", icon("chart-simple"), "Résultats reproductibles")
        )
      ),
      div(
        class = "hero-visual",
        tags$svg(
          class = "route-illustration",
          viewBox = "0 0 480 280",
          `aria-hidden` = "true",
          tags$path(class = "route-line route-line-a", d = "M95 158 C110 78 193 68 240 130 S338 202 390 112"),
          tags$path(class = "route-line route-line-b", d = "M95 158 C142 219 190 218 240 130 S328 69 390 112"),
          tags$path(class = "route-line route-line-a", d = "M95 158 C151 135 183 94 240 130 S335 151 390 112"),
          tags$circle(class = "route-node", cx = 140, cy = 101, r = 9),
          tags$circle(class = "route-node", cx = 188, cy = 197, r = 9),
          tags$circle(class = "route-node", cx = 240, cy = 130, r = 10),
          tags$circle(class = "route-node", cx = 302, cy = 82, r = 9),
          tags$circle(class = "route-node", cx = 335, cy = 178, r = 9),
          tags$circle(class = "route-node", cx = 390, cy = 112, r = 9),
          tags$circle(class = "route-depot", cx = 95, cy = 158, r = 17),
          tags$text(class = "route-label", x = 68, y = 194, "Dépôt")
        )
      )
    ),
    div(
      class = "home-section",
      h2("Un espace clair pour explorer vos résultats"),
      p("Accédez rapidement aux données, aux comparaisons et aux solutions calculées.")
    ),
    div(
      class = "feature-grid",
      feature_card(
        "database",
        "Explorer les données",
        "Inspectez les instances, leurs contrôles qualité et les distances entre clients."
      ),
      feature_card(
        "scale-balanced",
        "Comparer les méthodes",
        "Évaluez les distances, les temps de calcul, la mémoire et les écarts aux références."
      ),
      feature_card(
        "route",
        "Visualiser les tournées",
        "Parcourez les itinéraires calculés et examinez les visites de chaque véhicule."
      )
    ),
    div(
      class = "home-note",
      icon("circle-info"),
      span(
        "Les expériences sont exécutées en Python. Le tableau de bord lit les résultats ",
        "enregistrés et ne relance aucun calcul."
      )
    )
  )
}

algorithmes_ui <- function() {
  carte <- function(titre, famille, texte, limite) {
    card(card_header(titre, span(class = "badge bg-secondary ms-2", famille)),
         card_body(p(texte), p(tags$strong("Limite : "), limite)))
  }
  div(
    class = "page-content",
    page_heading(
      "MÉTHODES",
      "Six approches, six compromis",
      "Découvrez les principes de chaque algorithme et les limites à garder en tête lors de la comparaison."
    ),
    layout_columns(
      col_widths = c(6, 6),
      carte(
        "Plus proche voisin", "Heuristique",
        "Depuis le dépôt, va toujours au client faisable le plus proche, puis rentre quand le véhicule est plein. Complexité O(n²).",
        "Les derniers trajets sont souvent très longs."
      ),
      carte(
        "Clarke & Wright", "Heuristique",
        "Part d'un aller-retour par client, puis fusionne les tournées dans l'ordre des plus grandes économies de distance. Complexité O(n² log n).",
        "Une fusion n'est jamais remise en cause."
      ),
      carte(
        "Algorithme génétique", "Métaheuristique",
        "Chaque individu est une permutation des clients, découpée en tournées (Split). Sélection par tournoi, croisement OX, mutation par inversion, puis recherche locale. Il démarre de solutions Clarke & Wright et plus proche voisin.",
        "Plusieurs réglages ; résultat variable selon la graine."
      ),
      carte(
        "Recherche tabou", "Métaheuristique",
        "Part de Clarke & Wright et applique le meilleur mouvement (déplacement, échange, 2-opt, 2-opt*) parmi les plus proches voisins. Un client déplacé devient tabou quelques itérations.",
        "Le coût du voisinage grandit avec la taille."
      ),
      carte(
        "Branch and Bound", "Exacte",
        "Explore un arbre (ajouter un client ou rentrer au dépôt) et élague avec une borne inférieure simple.",
        "Explosion combinatoire : ne prouve l'optimum que sur de très petites instances."
      ),
      carte(
        "MILP (HiGHS)", "Exacte",
        "Modèle linéaire en nombres entiers avec variables d'arcs et contraintes de charge, résolu par le solveur libre HiGHS.",
        "Le modèle est énorme à 500 clients et plus : la solution rendue peut être très mauvaise."
      )
    )
  )
}

apropos_ui <- function() {
  div(
    class = "page-content",
    page_heading(
      "À PROPOS",
      "À propos de RouteLab",
      "Un projet d’optimisation combinatoire qui compare plusieurs méthodes pour le problème de tournées de véhicules."
    ),
    layout_columns(
      col_widths = c(7, 5),
      card(
        card_header("Le projet"),
        card_body(
          p("Les expériences sont exécutées en Python, puis leurs résultats sont présentés dans cette application R Shiny."),
          p("Aucun modèle de Machine Learning n'est entraîné. La partie « MLOps » désigne ici l'automatisation et la reproductibilité des expérimentations d'optimisation."),
          p("Équipe : à compléter.")
        )
      ),
      card(
        card_header("À interpréter avec prudence"),
        card_body(
          tags$ul(
            tags$li("Les deux instances ont des règles de demande différentes : l'écart entre 501 et 1 001 points n'est pas dû à la taille seule."),
            tags$li("La référence de X501 vient du solveur PyVRP ; son optimalité n'est pas prouvée."),
            tags$li("Les mesures de temps et de mémoire dépendent de la machine indiquée dans les résultats.")
          )
        )
      )
    )
  )
}
