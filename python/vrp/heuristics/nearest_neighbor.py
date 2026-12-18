"""Plus proche voisin : aller au client faisable le plus proche. Complexité O(n²)."""
import numpy as np


def solve(inst, d, **_):
    free = np.ones(inst.n_clients + 1, dtype=bool)
    free[0] = False
    routes = []
    while free.any():
        route, load, here = [], 0, 0
        while True:
            ok = free & (inst.demands <= inst.capacity - load)
            if not ok.any():
                break                                   # véhicule plein : retour
            here = int(np.where(ok, d[here], np.inf).argmin())
            route.append(here)
            load += int(inst.demands[here])
            free[here] = False
        routes.append(route)
    return {"routes": routes, "status": "réalisable"}
