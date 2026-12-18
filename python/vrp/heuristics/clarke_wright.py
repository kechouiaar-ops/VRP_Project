"""Clarke & Wright (version parallèle). Complexité O(n² log n)."""
import numpy as np


def solve(inst, d, **_):
    n = inst.n_clients
    # Au départ : un aller-retour par client.
    routes = {i: [i] for i in range(1, n + 1)}
    load = {i: int(inst.demands[i]) for i in routes}
    route_of = {i: i for i in routes}
    # Économie s(i,j) = d(0,i) + d(0,j) - d(i,j)
    i, j = np.triu_indices(n, 1)
    i, j = i + 1, j + 1
    s = d[0, i] + d[0, j] - d[i, j]
    for k in np.argsort(-s, kind="stable"):
        if s[k] <= 0:
            break
        a, b = int(i[k]), int(j[k])
        ra, rb = route_of[a], route_of[b]
        if ra == rb or load[ra] + load[rb] > inst.capacity:
            continue
        A, B = routes[ra], routes[rb]
        if a not in (A[0], A[-1]) or b not in (B[0], B[-1]):
            continue                                    # a et b doivent être en bout
        if A[-1] != a:
            A.reverse()
        if B[0] != b:
            B.reverse()
        A.extend(B)
        load[ra] += load[rb]
        for c in B:
            route_of[c] = ra
        del routes[rb], load[rb]
    return {"routes": list(routes.values()), "status": "réalisable"}
