"""Fonction d'évaluation et contraintes COMMUNES aux six algorithmes.

Une solution = liste de tournées ; une tournée = liste de clients (sans le dépôt).
"""


def route_cost(route, d) -> float:
    path = [0, *route, 0]
    return float(sum(d[a][b] for a, b in zip(path, path[1:])))


def total_cost(routes, d) -> float:
    return sum(route_cost(r, d) for r in routes)


def violations(routes, inst) -> list:
    """Retourne la liste des contraintes violées (vide = solution réalisable)."""
    errors, seen = [], [c for r in routes for c in r]
    if sorted(seen) != list(range(1, inst.n_clients + 1)):
        errors.append("chaque client doit être visité exactement une fois")
    for k, r in enumerate(routes):
        if not r:
            errors.append(f"tournée {k} vide")
        if sum(int(inst.demands[c]) for c in r if 0 < c <= inst.n_clients) > inst.capacity:
            errors.append(f"tournée {k} : capacité dépassée")
    return errors
