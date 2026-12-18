# Projet VRP (CVRP) : six méthodes de résolution

## Lancer
```bash
python -m venv .venv
source .venv/bin/activate          # Windows : .venv\Scripts\activate
pip install -r requirements.txt
python -m pytest -q tests
cd python
python main.py run --time 60 --seeds 5   # environ 45 minutes
python reference.py 120                  # référence externe pour X501
python main.py summary
python plots.py
```
`main.py run` réécrit les résultats. Ne pas utiliser la machine pendant les mesures.
Testé sous Linux. La mesure de mémoire (module `resource`) ne fonctionne pas sous Windows natif :
utiliser WSL ou Docker.

## Données
| Nom | Contenu | Référence pour le gap |
|---|---|---|
| X501 | X-n502-k39 sans son dernier client (500 clients) | PyVRP, 120 s (externe, non prouvée optimale) |
| X-n1001-k43 | fichier original (1000 clients) | 72332, CVRPLIB, octobre 2026 |
| X-n502-k39 | fichier original, pour validation | 69226, CVRPLIB |
| mini8, 10, 12 | premiers clients de X-n1001, capacité réduite | optimum prouvé par les méthodes exactes |

Distances euclidiennes arrondies à l'entier (convention EUC_2D de CVRPLIB). Nombre de véhicules libre.
Les deux instances principales ont des règles de demande différentes (unitaires et Q=13 ; 1 à 10 et Q=131) :
l'effet de la taille seule n'est donc pas isolé. À écrire dans le rapport.

## Résultats mesurés
Machine : Linux, 2 CPU, Python 3.13. Limite : 60 s par exécution. 5 graines pour les métaheuristiques.

| Instance | Méthode | Distance moyenne | Gap % | Temps (s) | Mémoire (Mo) | Statut |
|---|---|---|---|---|---|---|
| X501 | plus_proche_voisin | 72037 | 3.91 | 0.0 | 89.8 | réalisable |
| X501 | clarke_wright | 71253 | 2.78 | 0.05 | 89.8 | réalisable |
| X501 | genetique | 69792 | 0.67 | 60.01 | 89.8 | réalisable |
| X501 | tabou | 70623 | 1.87 | 60.0 | 60.04 | réalisable |
| X501 | branch_and_bound | 74464 | 7.41 | 60.06 | 62.7 | interrompu_réalisable |
| X501 | milp | 494479 | 613.29 | 60.35 | 2746.8 | interrompu_réalisable |
| X-n1001-k43 | plus_proche_voisin | 86496 | 19.58 | 0.0 | 89.8 | réalisable |
| X-n1001-k43 | clarke_wright | 77398 | 7.0 | 0.23 | 89.8 | réalisable |
| X-n1001-k43 | genetique | 76064 | 5.16 | 60.01 | 112.34 | réalisable |
| X-n1001-k43 | tabou | 76741 | 6.1 | 60.01 | 112.24 | réalisable |
| X-n1001-k43 | branch_and_bound | 92819 | 28.32 | 60.28 | 133.6 | interrompu_réalisable |
| X-n1001-k43 | milp | 1174936 | 1524.37 | 61.24 | 5398.6 | interrompu_réalisable |
| X-n502-k39 | plus_proche_voisin | 72113 | 4.17 | 0.0 | 89.8 | réalisable |
| X-n502-k39 | clarke_wright | 72306 | 4.45 | 0.05 | 89.8 | réalisable |
| X-n502-k39 | genetique | 69889 | 0.96 | 60.01 | 89.8 | réalisable |
| X-n502-k39 | tabou | 71672 | 3.53 | 60.0 | 60.16 | réalisable |
| X-n502-k39 | branch_and_bound | 74505 | 7.63 | 60.06 | 89.8 | interrompu_réalisable |
| X-n502-k39 | milp | 506550 | 631.73 | 60.37 | 2705.8 | interrompu_réalisable |

## À savoir pour le rapport
- Tabou et génétique partent de Clarke & Wright. Le génétique est hybride (Split + recherche locale).
- MILP sur les grandes instances : la solution rendue est réalisable mais très mauvaise, sans preuve.
- Branch and Bound : solution interrompue ; sa borne inférieure est faible.
- La mémoire est le pic du processus, interpréteur Python compris (environ 90 Mo).
- "réalisable" ne veut pas dire "optimal". Seules les lignes "optimal" sont prouvées.

## Arborescence
`python/vrp/` code · `python/main.py` expériences · `tests/` · `data/raw` fichiers fournis ·
`data/results` CSV, tournées JSON (pour Shiny), figures.

## Reste à faire
Dashboard R Shiny, GitHub, Docker, Jenkins, Kubernetes, rapport, diapositives.

## Dashboard R Shiny
```bash
Rscript -e "install.packages(readLines('shiny/requirements-r.txt'))"
Rscript -e "shiny::runApp('shiny')"          # depuis la racine du projet
```
Le dashboard lit `data/results` et `data/processed` (variables `VRP_RESULTS_DIR` et `VRP_PROCESSED_DIR`
pour changer les dossiers, utiles avec Docker). Tests R : `Rscript -e "testthat::test_dir('shiny/tests/testthat')"`.
