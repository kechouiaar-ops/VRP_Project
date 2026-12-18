"""PLNE à deux indices avec contraintes de charge (MTZ), résolue par HiGHS.

x[i,j] = 1 si un véhicule va de i à j ; u[j] = charge cumulée après le client j.
  min Σ d[i,j] x[i,j]
  Σ_i x[i,j] = 1 et Σ_j x[i,j] = 1                     pour chaque client
  Σ_j x[0,j] = Σ_i x[i,0]                              équilibre au dépôt
  u[j] ≥ u[i] + q[j] − Q (1 − x[i,j])                  capacité et sous-tours
  q[j] ≤ u[j] ≤ Q
"""
import numpy as np
import highspy


def solve(inst, d, time_limit=60.0, **_):
    n, Q = inst.n_clients, inst.capacity
    N = n + 1
    q = inst.demands.astype(float)
    tail, head = np.nonzero(~np.eye(N, dtype=bool))       # tous les arcs i -> j
    A = len(tail)
    arc = np.full((N, N), -1)
    arc[tail, head] = np.arange(A)

    h = highspy.Highs()
    h.setOptionValue("output_flag", False)
    h.setOptionValue("time_limit", float(time_limit))
    h.setOptionValue("mip_rel_gap", 0.0)
    lower = np.concatenate([np.zeros(A), q[1:]])
    upper = np.concatenate([np.ones(A), np.full(n, float(Q))])
    h.addVars(A + n, lower, upper)
    h.changeColsCost(A, np.arange(A, dtype=np.int32), d[tail, head].astype(float))
    h.changeColsIntegrality(A, np.arange(A, dtype=np.int32),
                            np.full(A, highspy.HighsVarType.kInteger))

    def add(lo, up, cols, vals):
        h.addRow(lo, up, len(cols), np.asarray(cols, dtype=np.int32),
                 np.asarray(vals, dtype=float))

    for j in range(1, N):
        add(1, 1, arc[np.arange(N) != j, j], np.ones(n))
        add(1, 1, arc[j, np.arange(N) != j], np.ones(n))
    add(0, 0, np.concatenate([arc[0, 1:], arc[1:, 0]]),
        np.concatenate([np.ones(n), -np.ones(n)]))
    # u[i] - u[j] + Q x[i,j] <= Q - q[j]   (ajout en bloc, format creux)
    mask = (tail > 0) & (head > 0)
    i, j, a = tail[mask], head[mask], np.nonzero(mask)[0]
    m = len(a)
    if m:
        index = np.column_stack([A + i - 1, A + j - 1, a]).ravel().astype(np.int32)
        value = np.tile([1.0, -1.0, float(Q)], m)
        h.addRows(m, np.full(m, -highspy.kHighsInf), Q - q[j], 3 * m,
                  np.arange(0, 3 * m, 3, dtype=np.int32), index, value)
    h.run()

    info, model = h.getInfo(), h.getModelStatus()
    routes = []
    if info.primal_solution_status == 2:                  # 2 = solution réalisable
        x = np.array(h.getSolution().col_value[:A]) > 0.5
        nxt = {int(t): int(u) for t, u in zip(tail[x], head[x]) if t > 0}
        for first in head[x & (tail == 0)]:
            route, c = [], int(first)
            while c != 0:
                route.append(c)
                c = nxt[c]
            routes.append(route)
    if model == highspy.HighsModelStatus.kOptimal and routes:
        status = "optimal"
    else:
        status = "interrompu_réalisable" if routes else "interrompu_sans_solution"
    bound = float(info.mip_dual_bound)
    return {"routes": routes, "status": status,
            "lower_bound": bound if np.isfinite(bound) and bound > 0 else None}
