# Accès aux fichiers produits par Python. Aucune valeur n'est calculée ici :
# tout vient de data/results et data/processed.
results_dir <- Sys.getenv("VRP_RESULTS_DIR", unset = file.path("..", "data", "results"))
processed_dir <- Sys.getenv("VRP_PROCESSED_DIR", unset = file.path("..", "data", "processed"))

MAIN_INSTANCES <- c("X501", "X-n1001-k43")
ALGO_LABELS <- c(
  plus_proche_voisin = "Plus proche voisin", clarke_wright = "Clarke & Wright",
  genetique = "Algorithme génétique", tabou = "Recherche tabou",
  branch_and_bound = "Branch and Bound", milp = "MILP (HiGHS)"
)
METRICS <- c(
  "Distance moyenne" = "distance_moy", "Temps moyen (s)" = "temps_moy_s",
  "Pic mémoire moyen (Mo)" = "memoire_moy_Mo", "Gap moyen (%)" = "gap_moy_pct"
)

read_results_csv <- function(name) {
  path <- file.path(results_dir, name)
  validate(need(file.exists(path),
                paste("Fichier introuvable :", path, "- lancez d'abord python main.py run")))
  read.csv(path, encoding = "UTF-8", stringsAsFactors = FALSE)
}

load_summary <- function() {
  s <- read_results_csv("synthese.csv")
  s$points <- ifelse(s$instance == "X-n1001-k43", 1001, ifelse(s$instance == "X501", 501, NA))
  s$methode <- unname(ALGO_LABELS[s$algorithme])
  s
}

load_runs <- function() read_results_csv("resultats.csv")

load_instance <- function(name) {
  path <- file.path(processed_dir, paste0(name, ".csv"))
  validate(need(file.exists(path), paste("Instance introuvable :", path)))
  read.csv(path, encoding = "UTF-8")   # colonnes : id, x, y, demande (ligne 1 = dépôt)
}

# Meilleure exécution RÉALISABLE d'une méthode sur une instance (NULL si aucune).
load_best_routes <- function(instance, algorithme) {
  files <- list.files(file.path(results_dir, "routes"),
                      pattern = paste0("^", instance, "__", algorithme, "__.*\\.json$"),
                      full.names = TRUE)
  best <- NULL
  for (f in files) {
    sol <- jsonlite::fromJSON(f, simplifyVector = FALSE)
    if (isTRUE(sol$realisable) && length(sol$routes) > 0 &&
        (is.null(best) || sol$distance < best$distance)) best <- sol
  }
  best
}

# Libellé honnête du statut : réalisable n'est pas optimal.
status_label <- function(statut, algorithme) {
  if (is.na(statut)) return("inconnu")
  if (grepl("^optimal", statut)) return("Optimale prouvée")
  if (grepl("^interrompu_sans", statut)) return("Aucune solution")
  if (grepl("^interrompu", statut)) return("Réalisable, calcul interrompu (non prouvée)")
  if (algorithme %in% c("genetique", "tabou")) return("Réalisable, approchée")
  "Réalisable, heuristique"
}
