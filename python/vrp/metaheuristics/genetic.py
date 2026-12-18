"""Algorithme génétique hybride (mémétique).

Chromosome : permutation des clients ("tour géant"), découpé en tournées par la
procédure Split de Prins. Sélection par tournoi, croisement OX, mutation par
inversion, puis amélioration locale de l'enfant.
"""
import random
import time
from ..distance import neighbors
from ..evaluation import total_cost
from ..heuristics import clarke_wright, nearest_neighbor
from .moves import State


def split(tour, q, Q, d):
    """Découpage optimal d'un tour géant (programmation dynamique)."""
    n = len(tour)
    best, pred = [0.0] + [float("inf")] * n, [0] * (n + 1)
    for i in range(n):
        load, length = 0, 0.0
        for j in range(i, n):
            c = tour[j]
            load += q[c]
            if load > Q:
                break
            length = d[0][c] if j == i else length + d[tour[j - 1]][c]
            if best[i] + length + d[c][0] < best[j + 1]:
                best[j + 1], pred[j + 1] = best[i] + length + d[c][0], i
    routes, j = [], n
    while j > 0:
        routes.append(tour[pred[j]:j])
        j = pred[j]
    return routes[::-1]


def local_search(routes, inst, dist, near, rng, deadline):
    """Applique le premier mouvement améliorant tant qu'il en existe."""
    state = State(routes, inst, dist)
    order = list(range(1, inst.n_clients + 1))
    improved = True
    while improved and time.perf_counter() < deadline:
        improved = False
        rng.shuffle(order)
        for u in order:
            for delta, kind, a, v in state.moves(u, near[u]):
                if delta < -1e-9:
                    state.apply(kind, a, v)
                    improved = True
                    break
    return state.solution()


def ox(p1, p2, rng):
    """Croisement OX : un segment de p1, le reste dans l'ordre de p2."""
    a, b = sorted(rng.sample(range(len(p1)), 2))
    middle = p1[a:b + 1]
    used = set(middle)
    rest = [c for c in p2 if c not in used]
    return rest[:a] + middle + rest[a:]


def solve(inst, d, seed=0, time_limit=60.0, population=12, mutation_rate=0.3,
          k_neighbors=15, patience=500, **_):
    rng = random.Random(seed)
    start = time.perf_counter()
    deadline = start + time_limit
    near = neighbors(d, k_neighbors)
    dist, q, Q = d.tolist(), inst.demands.tolist(), inst.capacity

    def individual(tour):
        routes = local_search(split(tour, q, Q, dist), inst, dist, near, rng, deadline)
        return (total_cost(routes, dist), [c for r in routes for c in r], routes)

    flat = lambda sol: [c for r in sol["routes"] for c in r]
    base = flat(clarke_wright.solve(inst, d))
    pop = [individual(base), individual(flat(nearest_neighbor.solve(inst, d)))]
    while len(pop) < population and time.perf_counter() < start + 0.5 * time_limit:
        tour = base[:]                                  # variante perturbée de Clarke & Wright
        for _ in range(max(1, len(tour) // 50)):
            a, b = sorted(rng.sample(range(len(tour)), 2))
            b = min(b, a + 30)
            tour[a:b] = tour[a:b][::-1]
        pop.append(individual(tour))

    tournament = lambda: min(rng.sample(pop, min(3, len(pop))), key=lambda s: s[0])
    generation = stall = 0
    while time.perf_counter() < deadline and stall < patience:
        generation += 1
        child = ox(tournament()[1], tournament()[1], rng)
        if rng.random() < mutation_rate:
            a, b = sorted(rng.sample(range(len(child)), 2))
            child[a:b] = child[a:b][::-1]
        new = individual(child)
        stall += 1
        if new[0] < min(s[0] for s in pop) - 1e-9:
            stall = 0
        worst = max(range(len(pop)), key=lambda i: pop[i][0])
        if new[0] < pop[worst][0] and all(abs(new[0] - s[0]) > 1e-9 for s in pop):
            pop[worst] = new                            # pas de doublons
    return {"routes": min(pop, key=lambda s: s[0])[2], "status": "réalisable",
            "iterations": generation}
