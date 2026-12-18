"""Matrice des distances euclidiennes."""
import time
import numpy as np


def distance_matrix(coords: np.ndarray, rounded: bool = True) -> np.ndarray:
    """d(i,j) = sqrt((xi-xj)² + (yi-yj)²), calcul vectorisé NumPy.

    rounded=True : arrondi à l'entier le plus proche (convention EUC_2D de TSPLIB,
    nécessaire pour comparer avec les valeurs publiées de CVRPLIB).
    """
    diff = coords[:, None, :] - coords[None, :, :]
    d = np.sqrt((diff ** 2).sum(axis=2))
    return np.floor(d + 0.5) if rounded else d


def timed_matrix(coords, rounded=True):
    t = time.perf_counter()
    d = distance_matrix(coords, rounded)
    return d, {"temps_s": time.perf_counter() - t, "memoire_Mo": d.nbytes / 1e6}


def neighbors(d: np.ndarray, k: int = 20) -> list:
    """Les k clients les plus proches de chaque nœud (le dépôt est exclu)."""
    order = np.argsort(d, axis=1, kind="stable")
    return [[int(j) for j in row if j != 0 and j != i][:k] for i, row in enumerate(order)]
