"""Lance les expériences. Chaque exécution tourne dans un processus séparé,
ce qui permet de mesurer le pic mémoire et d'imposer une limite de temps.

  python main.py prepare                 contrôles qualité et instances dérivées
  python main.py run --time 60 --seeds 5 toutes les expériences
  python main.py summary                 tableau comparatif
"""
import argparse
import csv
import json
import multiprocessing as mp
import platform
import statistics
import time
from pathlib import Path

import psutil

try:
    import resource
except ImportError:  # Windows
    resource = None

from vrp.instance import read_vrplib, subset, quality_report
from vrp.distance import timed_matrix
from vrp.evaluation import total_cost, route_cost, violations
from vrp.heuristics import nearest_neighbor, clarke_wright
from vrp.metaheuristics import genetic, tabu_search
from vrp.exact_methods import branch_and_bound, milp

ROOT = Path(__file__).resolve().parents[1]
RAW, PROCESSED, RESULTS = (ROOT / "data" / p for p in ("raw", "processed", "results"))

ALGORITHMS = {
    "plus_proche_voisin": nearest_neighbor.solve,
    "clarke_wright": clarke_wright.solve,
    "genetique": genetic.solve,
    "tabou": tabu_search.solve,
    "branch_and_bound": branch_and_bound.solve,
    "milp": milp.solve,
}
STOCHASTIC = {"genetique", "tabou"}
# Meilleures solutions connues (CVRPLIB). Pas de référence pour la version à 501 points.
BKS = {"X-n502-k39": 69226, "X-n1001-k43": 72332}


def peak_memory_mb():
    if resource is not None:
        peak_rss = resource.getrusage(resource.RUSAGE_SELF).ru_maxrss
        scale = 1024 if platform.system() == "Linux" else 1024 ** 2
        return peak_rss / scale
    memory = psutil.Process().memory_info()
    peak_rss = getattr(memory, "peak_wset", None)
    if peak_rss is None:
        peak_rss = memory.rss
    return peak_rss / (1024 ** 2)


def find(name):
    return next(RAW.glob(f"*{name}.vrp"))


def load_instances() -> dict:
    medium = read_vrplib(find("X-n502-k39"))
    large = read_vrplib(find("X-n1001-k43"))
    out = {"X501": subset(medium, 500, name="X501"),      # instance principale moyenne
           large.name: large,                             # instance principale grande
           medium.name: medium}                           # validation (valeur publiée)
    # Petites instances de validation des méthodes exactes (capacité réduite : 2+ tournées).
    for n in (8, 10, 12):
        s = subset(large, n, name=f"mini{n}")
        s.capacity = max(int(s.demands.max()), -(-int(s.demands.sum()) // 3))
        out[s.name] = s
    return out


MAIN = ["X501", "X-n1001-k43"]


def _worker(queue, inst, algorithm, params):
    d, _ = timed_matrix(inst.coords)
    t = time.perf_counter()
    out = ALGORITHMS[algorithm](inst, d, **params)
    out["time_s"] = time.perf_counter() - t
    out["peak_memory_MB"] = peak_memory_mb()
    if out["routes"]:
        out["distance"] = total_cost(out["routes"], d)
        out["route_distances"] = [route_cost(r, d) for r in out["routes"]]
        out["violations"] = violations(out["routes"], inst)
    queue.put(out)


def run_one(inst, algorithm, seed=0, time_limit=60.0):
    ctx = mp.get_context("spawn")
    queue = ctx.Queue()
    p = ctx.Process(target=_worker, args=(queue, inst, algorithm,
                                          {"seed": seed, "time_limit": time_limit}))
    p.start()
    deadline = time.time() + 2 * time_limit + 120         # limite dure de sécurité
    out = None
    while out is None and time.time() < deadline:
        try:
            out = queue.get(timeout=1)
        except Exception:
            if not p.is_alive() and queue.empty():
                break
    if out is None:
        status = "arrêt_forcé_temps" if p.is_alive() else "échec_processus_mémoire_probable"
        if p.is_alive():
            p.kill()
        out = {"routes": [], "status": status}
    p.join()
    feasible = bool(out["routes"]) and not out.get("violations")
    ref = BKS.get(inst.name)
    row = {
        "instance": inst.name, "points": inst.n_clients + 1, "algorithme": algorithm,
        "graine": seed if algorithm in STOCHASTIC else "",
        "limite_s": time_limit, "statut": out["status"], "realisable": feasible,
        "distance": out.get("distance", ""), "vehicules": len(out["routes"]) or "",
        "temps_s": round(out["time_s"], 3) if "time_s" in out else "",
        "memoire_pic_Mo": round(out["peak_memory_MB"], 1) if "peak_memory_MB" in out else "",
        "borne_inf": out.get("lower_bound") or "",
        "reference": ref or "",
        "gap_reference_pct": round(100 * (out["distance"] - ref) / ref, 2)
        if ref and feasible else "",
        "iterations": out.get("iterations", ""),
        "machine": f"{platform.machine()} {mp.cpu_count()} CPU, Python {platform.python_version()}",
    }
    name = f"{inst.name}__{algorithm}__{seed}.json"
    (RESULTS / "routes").mkdir(parents=True, exist_ok=True)
    (RESULTS / "routes" / name).write_text(json.dumps(
        {**row, "routes": out["routes"], "distances_tournees": out.get("route_distances", [])},
        ensure_ascii=False))
    return row


def prepare():
    PROCESSED.mkdir(parents=True, exist_ok=True)
    RESULTS.mkdir(parents=True, exist_ok=True)
    quality, matrices = [], []
    for name, inst in load_instances().items():
        quality.append(quality_report(inst))
        d, stats = timed_matrix(inst.coords)
        matrices.append({"instance": name, "points": len(d), **stats})
        with open(PROCESSED / f"{name}.csv", "w", newline="") as f:
            w = csv.writer(f)
            w.writerow(["id", "x", "y", "demande"])
            for i, (xy, q) in enumerate(zip(inst.coords, inst.demands)):
                w.writerow([i, *xy, q])
    write(RESULTS / "qualite_donnees.csv", quality)
    write(RESULTS / "matrices.csv", matrices)


def write(path, rows):
    with open(path, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]))
        w.writeheader()
        w.writerows(rows)


def run(time_limit, seeds):
    prepare()
    instances, rows = load_instances(), []
    for name, inst in instances.items():
        for algorithm in ALGORITHMS:
            for seed in range(seeds if algorithm in STOCHASTIC else 1):
                if algorithm in STOCHASTIC and name.startswith("mini"):
                    limit = min(time_limit, 5.0)
                else:
                    limit = time_limit
                rows.append(run_one(inst, algorithm, seed, limit))
                print(name, algorithm, seed, rows[-1]["statut"], rows[-1]["distance"], flush=True)
                write(RESULTS / "resultats.csv", rows)    # sauvegarde au fil de l'eau
    summary()


def summary():
    rows = list(csv.DictReader(open(RESULTS / "resultats.csv", encoding="utf-8")))
    refs = dict(BKS)                                      # valeurs publiées
    ref_file = RESULTS / "reference.json"                 # référence externe (X501)
    if ref_file.exists():
        refs.update({k: v["distance"] for k, v in json.loads(ref_file.read_text()).items()})
    for r in rows:
        ref = refs.get(r["instance"])
        if ref and r["distance"] and r["realisable"] == "True":
            r["reference"] = ref
            r["gap_reference_pct"] = round(100 * (float(r["distance"]) - ref) / ref, 2)
    write(RESULTS / "resultats.csv", rows)
    groups = {}
    for r in rows:
        groups.setdefault((r["instance"], r["algorithme"]), []).append(r)
    table = []
    for (inst, algo), g in groups.items():
        num = lambda k: [float(r[k]) for r in g if r[k] != ""]
        dist = num("distance")
        mean = lambda v: round(statistics.mean(v), 2) if v else ""
        table.append({
            "instance": inst, "algorithme": algo, "executions": len(g),
            "distance_moy": mean(dist), "distance_min": min(dist, default=""),
            "distance_max": max(dist, default=""),
            "distance_ecart_type": round(statistics.stdev(dist), 2) if len(dist) > 1 else "",
            "temps_moy_s": mean(num("temps_s")), "memoire_moy_Mo": mean(num("memoire_pic_Mo")),
            "vehicules_moy": mean(num("vehicules")), "gap_moy_pct": mean(num("gap_reference_pct")),
            "statut": "/".join(sorted({r["statut"] for r in g})),
        })
    write(RESULTS / "synthese.csv", table)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("command", choices=["prepare", "run", "summary"])
    ap.add_argument("--time", type=float, default=60.0, help="limite par exécution (s)")
    ap.add_argument("--seeds", type=int, default=5)
    args = ap.parse_args()
    {"prepare": prepare, "summary": summary,
     "run": lambda: run(args.time, args.seeds)}[args.command]()
