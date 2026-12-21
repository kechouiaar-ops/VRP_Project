import itertools
import sys
from pathlib import Path
from types import SimpleNamespace
import numpy as np
import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "python"))
import main
from vrp.instance import Instance
from vrp.distance import distance_matrix
from vrp.evaluation import total_cost, violations


def brute_force(inst, d):
    """Optimum par énumération : référence indépendante pour tester les méthodes exactes."""
    from vrp.metaheuristics.genetic import split
    q, Q, dl = inst.demands.tolist(), inst.capacity, d.tolist()
    return min(total_cost(split(list(p), q, Q, dl), d)
               for p in itertools.permutations(range(1, inst.n_clients + 1)))


def random_instance(seed, n=6):
    rng = np.random.default_rng(seed)
    q = np.r_[0, rng.integers(1, 5, n)]
    return Instance("test", rng.integers(0, 100, (n + 1, 2)).astype(float), q, 8)


def test_lecture():
    inst = main.load_instances()
    assert inst["X501"].n_clients == 500
    assert inst["X-n1001-k43"].n_clients == 1000


def test_mesure_memoire_pic_windows(monkeypatch):
    peak_bytes = 24 * 1024 ** 2
    process = SimpleNamespace(
        memory_info=lambda: SimpleNamespace(peak_wset=peak_bytes))
    monkeypatch.setattr(main, "resource", None)
    monkeypatch.setattr(main.psutil, "Process", lambda: process)

    assert main.peak_memory_mb() == 24


def test_matrice():
    d = distance_matrix(np.array([[0, 0], [3, 4]]))
    assert d[0, 1] == d[1, 0] == 5 and d[0, 0] == 0


def test_evaluation_et_contraintes():
    inst = Instance("t", np.array([[0, 0], [3, 4], [6, 8]]), np.array([0, 2, 2]), 3)
    d = distance_matrix(inst.coords)
    assert total_cost([[1], [2]], d) == 30
    assert violations([[1], [2]], inst) == []
    assert violations([[1, 2]], inst)          # capacité
    assert violations([[1]], inst)             # client oublié
    assert violations([[1], [1], [2]], inst)   # client visité deux fois


@pytest.mark.parametrize("algorithm", list(main.ALGORITHMS))
def test_solution_realisable(algorithm):
    inst = random_instance(1, 8)
    d = distance_matrix(inst.coords)
    out = main.ALGORITHMS[algorithm](inst, d, time_limit=3)
    assert violations(out["routes"], inst) == []


@pytest.mark.parametrize("seed", range(8))
@pytest.mark.parametrize("algorithm", ["branch_and_bound", "milp"])
def test_exactes_retrouvent_l_optimum(algorithm, seed):
    inst = random_instance(seed)
    d = distance_matrix(inst.coords)
    out = main.ALGORITHMS[algorithm](inst, d, time_limit=30)
    assert out["status"] == "optimal"
    assert total_cost(out["routes"], d) == pytest.approx(brute_force(inst, d))


@pytest.mark.parametrize("algorithm", ["genetique", "tabou"])
def test_cout_coherent(algorithm):
    """Les gains incrémentaux ne doivent pas produire de tournée invalide à grande taille."""
    inst = main.load_instances()["X501"]
    d = distance_matrix(inst.coords)
    out = main.ALGORITHMS[algorithm](inst, d, time_limit=8)
    assert violations(out["routes"], inst) == []
    cw = main.ALGORITHMS["clarke_wright"](inst, d)["routes"]
    assert total_cost(out["routes"], d) <= total_cost(cw, d)
