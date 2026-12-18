"""Lecture, contrôle et dérivation des instances CVRP au format VRPLIB."""
from dataclasses import dataclass
from pathlib import Path
import numpy as np


@dataclass
class Instance:
    name: str
    coords: np.ndarray    # (n+1, 2) ; l'indice 0 est le dépôt
    demands: np.ndarray   # (n+1,) ; demande du dépôt = 0
    capacity: int

    @property
    def n_clients(self) -> int:
        return len(self.demands) - 1

    @property
    def min_vehicles(self) -> int:
        return -(-int(self.demands.sum()) // self.capacity)   # arrondi supérieur


def read_vrplib(path) -> Instance:
    """Lit un fichier .vrp (EUC_2D). Refuse un fichier incomplet."""
    header, coords, demands, depots, section = {}, {}, {}, [], None
    for raw in Path(path).read_text().splitlines():
        line = raw.strip()
        if not line or line == "EOF":
            continue
        if line.endswith("_SECTION"):
            section = line
        elif section is None:
            key, _, value = line.partition(":")
            header[key.strip()] = value.strip()
        elif section == "NODE_COORD_SECTION":
            i, x, y = line.split()
            coords[int(i)] = (float(x), float(y))
        elif section == "DEMAND_SECTION":
            i, q = line.split()
            demands[int(i)] = int(q)
        elif section == "DEPOT_SECTION" and line != "-1":
            depots.append(int(line))
    n = int(header["DIMENSION"])
    if header["EDGE_WEIGHT_TYPE"] != "EUC_2D":
        raise ValueError("Seul EUC_2D est pris en charge")
    ids = list(range(1, n + 1))
    if sorted(coords) != ids or sorted(demands) != ids:
        raise ValueError("Valeurs manquantes dans les coordonnées ou les demandes")
    if depots != [1]:
        raise ValueError("On attend un seul dépôt, le nœud 1")
    return Instance(header["NAME"], np.array([coords[i] for i in ids]),
                    np.array([demands[i] for i in ids]), int(header["CAPACITY"]))


def subset(inst: Instance, n_clients: int, capacity=None, name=None) -> Instance:
    """Garde le dépôt et les n_clients premiers clients (règle fixe, reproductible)."""
    k = n_clients + 1
    return Instance(name or f"{inst.name}-first{n_clients}", inst.coords[:k].copy(),
                    inst.demands[:k].copy(), capacity or inst.capacity)


def quality_report(inst: Instance) -> dict:
    """Contrôles et statistiques descriptives."""
    c, q = inst.coords, inst.demands[1:]
    _, counts = np.unique(c, axis=0, return_counts=True)
    return {
        "instance": inst.name, "points": len(c), "clients": inst.n_clients,
        "capacite": inst.capacity, "vehicules_min": inst.min_vehicles,
        "coordonnees_dupliquees": int((counts - 1).sum()),
        "valeurs_non_finies": int((~np.isfinite(c)).sum()),
        "x_min": float(c[:, 0].min()), "x_max": float(c[:, 0].max()),
        "y_min": float(c[:, 1].min()), "y_max": float(c[:, 1].max()),
        "demande_min": int(q.min()), "demande_max": int(q.max()),
        "demande_moyenne": round(float(q.mean()), 3),
        "demande_ecart_type": round(float(q.std()), 3),
        "demande_totale": int(q.sum()),
        "demandes_valides": bool((q > 0).all() and (q <= inst.capacity).all()),
    }
