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
  expect_setequal(unique(s$algorithme[s$instance == "X501"]), names(ALGO_LABELS))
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
