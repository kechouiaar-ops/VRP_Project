accueil_ui <- function() {
  div(class = "container py-4",
    h2("Problème de tournées de véhicules avec capacités (CVRP)"),
    p("Un dépôt central doit servir des clients avec une flotte de véhicules de même capacité.",
      "Chaque client est visité une fois, chaque tournée part du dépôt et y revient,",
      "et la somme des demandes d'une tournée ne dépasse pas la capacité.",
      "L'objectif est de minimiser la distance totale."),
    h4("Objectifs"),
    tags$ul(
      tags$li("Comparer six méthodes : deux heuristiques, deux métaheuristiques, deux méthodes exactes."),
      tags$li("Mesurer distance, temps, mémoire et écart à une référence."),
      tags$li("Étudier le passage de 501 à 1 001 points."),
      tags$li("Visualiser les tournées obtenues.")),
    p("Les calculs sont faits en Python. Ce tableau de bord ne fait que lire et afficher les résultats enregistrés.")
  )
}

algorithmes_ui <- function() {
  carte <- function(titre, famille, texte, limite) {
    card(card_header(titre, span(class = "badge bg-secondary ms-2", famille)),
         card_body(p(texte), p(tags$strong("Limite : "), limite)))
  }
  div(class = "container py-4",
    layout_columns(col_widths = c(6, 6),
      carte("Plus proche voisin", "Heuristique",
            "Depuis le dépôt, va toujours au client faisable le plus proche, puis rentre quand le véhicule est plein. Complexité O(n²).",
            "Les derniers trajets sont souvent très longs."),
      carte("Clarke & Wright", "Heuristique",
            "Part d'un aller-retour par client, puis fusionne les tournées dans l'ordre des plus grandes économies de distance. Complexité O(n² log n).",
            "Une fusion n'est jamais remise en cause."),
      carte("Algorithme génétique", "Métaheuristique",
            "Chaque individu est une permutation des clients, découpée en tournées (Split). Sélection par tournoi, croisement OX, mutation par inversion, puis recherche locale. Il démarre de solutions Clarke & Wright et plus proche voisin.",
            "Plusieurs réglages ; résultat variable selon la graine."),
      carte("Recherche tabou", "Métaheuristique",
            "Part de Clarke & Wright et applique le meilleur mouvement (déplacement, échange, 2-opt, 2-opt*) parmi les plus proches voisins. Un client déplacé devient tabou quelques itérations.",
            "Le coût du voisinage grandit avec la taille."),
      carte("Branch and Bound", "Exacte",
            "Explore un arbre (ajouter un client ou rentrer au dépôt) et élague avec une borne inférieure simple.",
            "Explosion combinatoire : ne prouve l'optimum que sur de très petites instances."),
      carte("MILP (HiGHS)", "Exacte",
            "Modèle linéaire en nombres entiers avec variables d'arcs et contraintes de charge, résolu par le solveur libre HiGHS.",
            "Le modèle est énorme à 500 clients et plus : la solution rendue peut être très mauvaise.")
    ))
}

apropos_ui <- function() {
  div(class = "container py-4",
    h3("À propos"),
    p("Projet universitaire : résolution du VRP par différentes méthodes, avec Python, R Shiny et une chaîne d'industrialisation."),
    p("Aucun modèle de Machine Learning n'est entraîné. La partie « MLOps » désigne ici l'automatisation et la reproductibilité des expérimentations d'optimisation."),
    h5("Limites à connaître"),
    tags$ul(
      tags$li("Les deux instances ont des règles de demande différentes : l'écart entre 501 et 1 001 points n'est pas dû à la taille seule."),
      tags$li("La référence de X501 vient du solveur PyVRP, optimalité non prouvée."),
      tags$li("Les mesures de temps et de mémoire dépendent de la machine indiquée dans resultats.csv.")),
    p("Équipe : à compléter.")
  )
}
