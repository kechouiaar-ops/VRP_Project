"""Vérifie que les fichiers Python contiennent ce que le dashboard R lit."""
import csv
import json
from pathlib import Path

RES = Path(__file__).resolve().parents[1] / "data" / "results"
PROC = RES.parent / "processed"


def header(path):
    return next(csv.reader(open(path, encoding="utf-8")))


def test_colonnes_lues_par_shiny():
    assert {"instance", "algorithme", "distance_moy", "temps_moy_s", "memoire_moy_Mo",
            "gap_moy_pct", "vehicules_moy", "executions", "statut"} <= set(header(RES / "synthese.csv"))
    assert {"instance", "algorithme", "graine", "statut", "realisable", "distance", "vehicules",
            "temps_s", "memoire_pic_Mo", "gap_reference_pct", "reference"} <= set(header(RES / "resultats.csv"))
    assert header(PROC / "X501.csv") == ["id", "x", "y", "demande"]
    assert {"instance", "points", "temps_s", "memoire_Mo"} <= set(header(RES / "matrices.csv"))


def test_fichier_tournees():
    sol = json.loads((RES / "routes" / "X501__clarke_wright__0.json").read_text())
    assert sorted(c for r in sol["routes"] for c in r) == list(range(1, 501))
    assert len(sol["distances_tournees"]) == len(sol["routes"])
    assert sol["realisable"] is True
