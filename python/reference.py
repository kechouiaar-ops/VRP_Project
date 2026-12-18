"""Référence EXTERNE pour X501 (pas de valeur publiée) : solveur PyVRP, hors des six méthodes.
python reference.py [secondes]
"""
import json
import sys
from importlib.metadata import version
import pyvrp
from pyvrp.stop import MaxRuntime
import main

inst = main.load_instances()["X501"]
path = main.PROCESSED / "X501.vrp"
lines = ["NAME : X501", "TYPE : CVRP", f"DIMENSION : {len(inst.demands)}",
         "EDGE_WEIGHT_TYPE : EUC_2D", f"CAPACITY : {inst.capacity}", "NODE_COORD_SECTION"]
lines += [f"{i} {x:.0f} {y:.0f}" for i, (x, y) in enumerate(inst.coords, 1)]
lines += ["DEMAND_SECTION"] + [f"{i} {q}" for i, q in enumerate(inst.demands, 1)]
lines += ["DEPOT_SECTION", "1", "-1", "EOF"]
path.write_text("\n".join(lines) + "\n")

data = pyvrp.read(path, round_func="round")
seconds = float(sys.argv[1]) if len(sys.argv) > 1 else 120
result = pyvrp.Model.from_data(data).solve(stop=MaxRuntime(seconds), seed=0, display=False)
assert result.is_feasible()
(main.RESULTS / "reference.json").write_text(json.dumps({"X501": {
    "distance": result.cost(), "source": f"PyVRP {version("pyvrp")}, {seconds:.0f} s, graine 0",
    "statut": "meilleure solution connue, optimalité non prouvée"}}, ensure_ascii=False))
print(result.cost())
