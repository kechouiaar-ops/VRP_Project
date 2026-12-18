"""Recherche tabou avec voisinage restreint aux plus proches voisins."""
import random
import time
from ..distance import neighbors
from ..evaluation import total_cost
from ..heuristics import clarke_wright
from .moves import State


def solve(inst, d, seed=0, time_limit=60.0, tenure=20, sample=100, k_neighbors=15,
          patience=10**9, **_):
    rng = random.Random(seed)
    start = time.perf_counter()
    near = neighbors(d, k_neighbors)
    dist = d.tolist()                                   # accès plus rapide qu'en NumPy
    state = State(clarke_wright.solve(inst, d)["routes"], inst, dist)
    cost = total_cost(state.routes, dist)
    best_cost, best = cost, state.solution()
    tabu = {}                                           # client -> itération de libération
    customers = list(range(1, inst.n_clients + 1))
    it = last_improvement = 0
    while time.perf_counter() - start < time_limit and it - last_improvement < patience:
        it += 1
        chosen = None
        for u in rng.sample(customers, min(sample, len(customers))):
            for move in state.moves(u, near[u]):
                delta = move[0]
                if chosen is not None and delta >= chosen[0]:
                    continue
                # Aspiration : un mouvement tabou est permis s'il bat le record.
                if tabu.get(u, 0) > it and cost + delta >= best_cost - 1e-9:
                    continue
                chosen = move
        if chosen is None:
            continue
        delta, kind, u, v = chosen
        state.apply(kind, u, v)
        cost += delta
        tabu[u] = it + tenure + rng.randrange(tenure)
        if cost < best_cost - 1e-9:
            best_cost, best, last_improvement = cost, state.solution(), it
    return {"routes": best, "status": "réalisable", "iterations": it}
