"""Mouvements de voisinage partagés par la recherche tabou et l'algorithme génétique.

Pour un client u et un voisin proche v :
  relocate : déplacer u juste après ou avant v
  swap     : échanger u et v
  2opt     : même tournée, inverser un segment
  2opt*    : tournées différentes, échanger les fins de tournées
Le gain est calculé en O(1) à partir des seules arêtes modifiées.
"""


class State:
    def __init__(self, routes, inst, d):
        self.d, self.q, self.Q = d, inst.demands.tolist(), inst.capacity
        self.routes = [list(r) for r in routes]
        self.where = {}
        self.load = [0] * len(self.routes)
        self.cum = {}                      # charge cumulée jusqu'au client inclus
        for k in range(len(self.routes)):
            self.refresh(k)

    def refresh(self, k):
        total = 0
        for p, c in enumerate(self.routes[k]):
            total += self.q[c]
            self.where[c] = (k, p)
            self.cum[c] = total
        self.load[k] = total

    def moves(self, u, near):
        """Génère (delta, type, u, v) pour les mouvements qui respectent la capacité."""
        d, q, Q = self.d, self.q, self.Q
        ru, pu = self.where[u]
        A = self.routes[ru]
        a = A[pu - 1] if pu > 0 else 0
        b = A[pu + 1] if pu + 1 < len(A) else 0
        out_u = d[a][b] - d[a][u] - d[u][b]
        for v in near:
            rv, pv = self.where[v]
            B = self.routes[rv]
            x = B[pv - 1] if pv > 0 else 0
            y = B[pv + 1] if pv + 1 < len(B) else 0
            fits = ru == rv or self.load[rv] + q[u] <= Q
            if fits and y != u:                       # u après v
                yield out_u + d[v][u] + d[u][y] - d[v][y], "after", u, v
            if fits and x != u:                       # u avant v
                yield out_u + d[x][u] + d[u][v] - d[x][v], "before", u, v
            if v != a and v != b and (ru == rv or (
                    self.load[ru] - q[u] + q[v] <= Q and self.load[rv] - q[v] + q[u] <= Q)):
                yield (d[a][v] + d[v][b] - d[a][u] - d[u][b]
                       + d[x][u] + d[u][y] - d[x][v] - d[v][y]), "swap", u, v
            if ru == rv:
                if pv > pu + 1:                       # inverse le segment b..v
                    yield d[u][v] + d[b][y] - d[u][b] - d[v][y], "2opt", u, v
            else:                                     # u->v puis échange des fins
                head_u, head_v = self.cum[u], self.cum[v] - q[v]
                if (head_u + self.load[rv] - head_v <= Q
                        and head_v + self.load[ru] - head_u <= Q):
                    yield d[u][v] + d[x][b] - d[u][b] - d[x][v], "2opt*", u, v

    def apply(self, kind, u, v):
        ru, pu = self.where[u]
        rv, pv = self.where[v]
        A, B = self.routes[ru], self.routes[rv]
        if kind == "swap":
            A[pu], B[pv] = v, u
        elif kind in ("after", "before"):
            A.pop(pu)
            B.insert(B.index(v) + (kind == "after"), u)
        elif kind == "2opt":
            A[pu + 1:pv + 1] = A[pu + 1:pv + 1][::-1]
        else:                                         # 2opt*
            self.routes[ru], self.routes[rv] = A[:pu + 1] + B[pv:], B[:pv] + A[pu + 1:]
        self.refresh(ru)
        if rv != ru:
            self.refresh(rv)

    def solution(self):
        return [list(r) for r in self.routes if r]
