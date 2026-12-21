# Lancer : R -e "testthat::test_dir('shiny/tests/testthat')"  (depuis la racine du projet)
# Charge les fonctions de l'application sans lancer le serveur.
library(testthat)
suppressMessages({library(shiny); library(bslib)})
for (f in list.files(file.path("..", "..", "R"), full.names = TRUE)) source(f)
results_dir <<- file.path("..", "..", "..", "data", "results")
processed_dir <<- file.path("..", "..", "..", "data", "processed")

test_that("le résumé contient les colonnes attendues", {
  s <- load_summary()
  expect_true(all(c("instance", "algorithme", "distance_moy", "temps_moy_s", "gap_moy_pct") %in% names(s)))
  expect_true("machine" %in% names(s))
  expect_setequal(unique(s$algorithme[s$instance == "X501"]), names(ALGO_LABELS))
})
test_that("les mesures de machines différentes sont identifiées et signalées", {
  s <- load_summary()
  validation <- s[s$instance == "X-n502-k39", ]
  expect_gt(length(unique(validation$machine)), 1)
  expect_match(machine_comparison_warning(validation), "machines différentes")
})
test_that("une solution chargée visite chaque client une fois", {
  sol <- load_best_routes("X501", "clarke_wright")
  expect_false(is.null(sol))
  expect_setequal(unlist(sol$routes), 1:500)
})
test_that("les statuts ne confondent pas réalisable et optimal", {
  expect_equal(status_label("optimal", "milp"), "Optimale prouvée")
  expect_false(status_label("réalisable", "tabou") == "Optimale prouvée")
  expect_false(status_label("interrompu_réalisable", "milp") == "Optimale prouvée")
})
test_that("une tournée absente du CSV reste historique et n'est pas chargée comme courante", {
  archived <- historical_routes("X-n1001-k43")
  expect_true(any(archived$Fichier == "X-n1001-k43__milp__0.json"))
  expect_true(all(grepl("^Historique", archived$Statut)))
  expect_null(load_best_routes("X-n1001-k43", "milp"))
})

test_that("performances_server affiche l'alerte multi-machines sur les instances principales", {
  orig_load_summary <- load_summary
  on.exit(assign("load_summary", orig_load_summary, envir = .GlobalEnv), add = TRUE)

  assign("load_summary", function() {
    data.frame(
      instance = c("X501", "X501"),
      algorithme = c("clarke_wright", "milp"),
      methode = c("Clarke & Wright", "MILP (HiGHS)"),
      distance_moy = c(71253, 494479),
      machine = c("machine-A", "machine-B"),
      stringsAsFactors = FALSE
    )
  }, envir = .GlobalEnv)

  shiny::testServer(performances_server, {
    session$setInputs(metric = "distance_moy", log = TRUE)
    expect_false(is.null(output$machine_warning))
    expect_match(as.character(output$machine_warning$html), "machines différentes")
  })

  assign("load_summary", function() {
    data.frame(
      instance = c("X501", "X-n1001-k43"),
      algorithme = c("clarke_wright", "clarke_wright"),
      methode = c("Clarke & Wright", "Clarke & Wright"),
      distance_moy = c(71253, 77398),
      machine = c("machine-A", "machine-A"),
      stringsAsFactors = FALSE
    )
  }, envir = .GlobalEnv)

  shiny::testServer(performances_server, {
    session$setInputs(metric = "distance_moy", log = TRUE)
    expect_null(output$machine_warning)
  })
})
