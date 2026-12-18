"""Graphiques à partir des résultats réels :  python plots.py"""
import csv
import json
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from main import load_instances, MAIN, ALGORITHMS, RESULTS
from vrp.distance import distance_matrix

FIG = RESULTS / "figures"
FIG.mkdir(parents=True, exist_ok=True)
rows = list(csv.DictReader(open(RESULTS / "synthese.csv", encoding="utf-8")))
instances = load_instances()


def bars(key, title, filename, log=False):
    fig, axes = plt.subplots(1, len(MAIN), figsize=(12, 4.5))
    for ax, name in zip(axes, MAIN):
        data = {r["algorithme"]: r for r in rows if r["instance"] == name}
        labels = list(ALGORITHMS)
        values = [float(data[a][key]) if data[a][key] else 0 for a in labels]
        ax.bar(labels, values)
        for i, a in enumerate(labels):
            if not data[a][key]:
                ax.text(i, 0.02, "aucune", rotation=90, ha="center",
                        transform=ax.get_xaxis_transform())
        if log:
            ax.set_yscale("log")
        ax.set_title(f"{title} : {name}")
        ax.tick_params(axis="x", rotation=60)
    fig.tight_layout()
    fig.savefig(FIG / filename, dpi=150)
    plt.close(fig)


bars("distance_moy", "Distance (échelle log)", "distances.png", log=True)
bars("temps_moy_s", "Temps en s (log)", "temps.png", log=True)
bars("memoire_moy_Mo", "Pic mémoire en Mo (log)", "memoire.png", log=True)
bars("gap_moy_pct", "Gap % (log)", "gaps.png", log=True)   # vide sans référence

for name in MAIN:
    inst = instances[name]
    d = distance_matrix(inst.coords)
    plt.figure(figsize=(7, 6))
    plt.imshow(d, cmap="viridis")
    plt.colorbar(label="distance")
    plt.title(f"Matrice de distance : {name}")
    plt.savefig(FIG / f"heatmap_{name}.png", dpi=150)
    plt.close()

    found = {}
    for path in (RESULTS / "routes").glob(f"{name}__*.json"):
        sol = json.loads(path.read_text())
        a = sol["algorithme"]
        if sol["realisable"] and (a not in found or sol["distance"] < found[a]["distance"]):
            found[a] = sol
    fig, axes = plt.subplots(2, 3, figsize=(18, 12))
    for ax, algorithm in zip(axes.ravel(), ALGORITHMS):
        ax.set_aspect("equal")
        if algorithm not in found:
            ax.set_title(f"{algorithm} : aucune solution")
            continue
        sol = found[algorithm]
        for k, route in enumerate(sol["routes"]):
            xy = inst.coords[[0, *route, 0]]
            ax.plot(xy[:, 0], xy[:, 1], lw=0.6, color=plt.cm.tab20(k % 20))
        ax.scatter(*inst.coords[1:].T, s=3, c="black")
        ax.scatter(*inst.coords[0], s=90, marker="s", c="red")
        ax.set_title(f"{algorithm} : {sol['distance']:.0f} ({sol['vehicules']} véhicules)")
    fig.suptitle(f"Tournées sur {name} (meilleure exécution de chaque méthode)")
    fig.tight_layout()
    fig.savefig(FIG / f"tournees_{name}.png", dpi=130)
    plt.close(fig)
