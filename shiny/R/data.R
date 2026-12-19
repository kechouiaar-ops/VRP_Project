# Accès aux fichiers produits par Python. Aucune valeur n'est calculée ici :
# tout vient de data/results et data/processed.
results_dir <- Sys.getenv("VRP_RESULTS_DIR", unset = file.path("..", "data", "results"))
processed_dir <- Sys.getenv("VRP_PROCESSED_DIR", unset = file.path("..", "data", "processed"))

MAIN_INSTANCES <- c("X501", "X-n1001-k43")
COMPARISON_INSTANCES <- c(MAIN_INSTANCES, "X-n502-k39")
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
  runs <- load_runs()
  machine_groups <- split(
    runs$machine,
    paste(runs$instance, runs$algorithme, sep = "\r")
  )
  s$machine <- vapply(seq_len(nrow(s)), function(i) {
    key <- paste(s$instance[i], s$algorithme[i], sep = "\r")
    machines <- unique(trimws(machine_groups[[key]]))
    machines <- sort(machines[!is.na(machines) & nzchar(machines)])
    if (length(machines)) paste(machines, collapse = " / ") else "Non renseignée"
  }, character(1))
  s$points <- ifelse(s$instance == "X-n1001-k43", 1001, ifelse(s$instance == "X501", 501, NA))
  s$methode <- unname(ALGO_LABELS[s$algorithme])
  s
}

load_runs <- function() read_results_csv("resultats.csv")

machine_comparison_warning <- function(data) {
  machines_by_instance <- split(data$machine, data$instance)
  different <- names(machines_by_instance)[vapply(machines_by_instance, function(x) {
    length(unique(x[!is.na(x) & nzchar(x)])) > 1
  }, logical(1))]
  if (!length(different)) return(NULL)
  paste(
    "Attention : les comparaisons de temps et de mémoire pour",
    paste(different, collapse = ", "),
    "portent sur des machines différentes. Les valeurs brutes ne sont pas normalisées."
  )
}

load_instance <- function(name) {
  path <- file.path(processed_dir, paste0(name, ".csv"))
  validate(need(file.exists(path), paste("Instance introuvable :", path)))
  read.csv(path, encoding = "UTF-8")   # colonnes : id, x, y, demande (ligne 1 = dépôt)
}

# Une tournée est courante uniquement si ses métadonnées correspondent à une ligne CSV.
route_matches_run <- function(solution, run) {
  same_value <- function(a, b) {
    if (is.null(a) || is.na(a) || identical(a, "")) return(is.na(b) || identical(b, ""))
    if (is.na(b) || identical(b, "")) return(FALSE)
    isTRUE(all.equal(as.character(a), as.character(b)))
  }
  same_value(solution$statut, run$statut) &&
    isTRUE(solution$realisable == as.logical(run$realisable)) &&
    same_value(solution$distance, run$distance) &&
    same_value(solution$machine, run$machine)
}

route_run <- function(solution, runs = load_runs()) {
  seed <- if (is.null(solution$graine)) "" else as.character(solution$graine)
  run_seeds <- ifelse(is.na(runs$graine), "", as.character(runs$graine))
  candidates <- runs[
    runs$instance == solution$instance &
      runs$algorithme == solution$algorithme &
      run_seeds == seed,
    , drop = FALSE
  ]
  if (nrow(candidates) != 1 || !route_matches_run(solution, candidates[1, ])) return(NULL)
  candidates[1, , drop = FALSE]
}

route_files <- function(instance) {
  list.files(
    file.path(results_dir, "routes"),
    pattern = paste0("^", instance, "__.*\\.json$"),
    full.names = TRUE
  )
}

historical_routes <- function(instance) {
  files <- route_files(instance)
  rows <- lapply(files, function(f) {
    solution <- jsonlite::fromJSON(f, simplifyVector = FALSE)
    if (!is.null(route_run(solution))) return(NULL)
    data.frame(
      Fichier = basename(f),
      Méthode = unname(ALGO_LABELS[solution$algorithme]),
      Graine = if (is.null(solution$graine) || identical(solution$graine, "")) NA else solution$graine,
      Statut = "Historique — absent ou différent de resultats.csv",
      `Statut enregistré` = solution$statut,
      Distance = if (is.null(solution$distance)) NA_real_ else solution$distance,
      Machine = if (is.null(solution$machine)) "Non renseignée" else solution$machine,
      check.names = FALSE,
      stringsAsFactors = FALSE
    )
  })
  rows <- Filter(Negate(is.null), rows)
  if (!length(rows)) return(data.frame())
  do.call(rbind, rows)
}

# Meilleure exécution RÉALISABLE courante d'une méthode (NULL si aucune).
load_best_routes <- function(instance, algorithme) {
  files <- list.files(file.path(results_dir, "routes"),
                      pattern = paste0("^", instance, "__", algorithme, "__.*\\.json$"),
                      full.names = TRUE)
  best <- NULL
  for (f in files) {
    sol <- jsonlite::fromJSON(f, simplifyVector = FALSE)
    run <- route_run(sol)
    if (!is.null(run) && isTRUE(sol$realisable) && length(sol$routes) > 0 &&
        (is.null(best) || sol$distance < best$distance)) best <- sol
  }
  if (!is.null(best)) best$provenance <- "Courant — concorde avec resultats.csv"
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
