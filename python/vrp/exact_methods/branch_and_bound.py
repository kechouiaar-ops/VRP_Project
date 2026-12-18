"""Branch and Bound en profondeur, sans solution initiale externe.

Branchement : ajouter un client à la tournée en cours, ou rentrer au dépôt.
Borne inférieure : coût actuel
  + pour chaque client restant, son arc entrant le moins cher
  + le retour au dépôt le moins cher possible.
"""
import sys
import time


class _Timeout(Exception):
    pass


def solve(inst, d, time_limit=60.0, **_):
    n, Q = inst.n_clients, inst.capacity
    d, q = d.tolist(), inst.demands.tolist()
    sys.setrecursionlimit(10000)
    into = [0.0] + [min(d[i][j] for i in range(n + 1) if i != j) for j in range(1, n + 1)]
    back = sorted(range(1, n + 1), key=lambda i: d[i][0])
    order = [sorted(range(1, n + 1), key=lambda j: d[i][j]) for i in range(n + 1)]
    # Depuis le dépôt : plus petit indice d'abord. Avec la règle de symétrie,
    # la première descente aboutit ainsi toujours à une solution complète.
    order[0] = list(range(1, n + 1))
    free = [False] + [True] * n
    routes, route = [], []
    best = {"cost": float("inf"), "routes": []}
    start, nodes = time.perf_counter(), 0

    def bound(here, cost, rest):
        if rest == 0:
            return cost + d[here][0]
        home = next(d[i][0] for i in back if free[i])
        return cost + remaining + home

    def explore(here, load, cost, rest, first_of_route):
        nonlocal nodes, remaining
        nodes += 1
        if nodes % 1000 == 0 and time.perf_counter() - start > time_limit:
            raise _Timeout
        if rest == 0:
            total = cost + d[here][0]
            if total < best["cost"] - 1e-9:
                best["cost"] = total
                best["routes"] = [r[:] for r in routes] + [route[:]]
            return
        if bound(here, cost, rest) >= best["cost"] - 1e-9:
            return                                       # élagage
        for j in order[here]:                            # 1) continuer la tournée
            # Symétrie : les premiers clients des tournées sont croissants.
            if not free[j] or load + q[j] > Q or (here == 0 and j <= first_of_route):
                continue
            free[j] = False
            route.append(j)
            remaining -= into[j]
            explore(j, load + q[j], cost + d[here][j], rest - 1,
                    j if here == 0 else first_of_route)
            remaining += into[j]
            route.pop()
            free[j] = True
        if here != 0:                                    # 2) rentrer au dépôt
            routes.append(route[:])
            saved = route[:]
            route.clear()
            explore(0, 0, cost + d[here][0], rest, first_of_route)
            route.extend(saved)
            routes.pop()

    remaining = sum(into)
    root = remaining + min(d[i][0] for i in range(1, n + 1))
    proven = True
    try:
        explore(0, 0, 0.0, n, 0)
    except _Timeout:
        proven = False
    if proven:
        status, lower = "optimal", best["cost"]
    else:
        status = "interrompu_réalisable" if best["routes"] else "interrompu_sans_solution"
        lower = root
    return {"routes": best["routes"], "status": status, "lower_bound": lower,
            "iterations": nodes}
