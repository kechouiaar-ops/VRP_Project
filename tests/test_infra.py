"""Contrôles statiques de l'infrastructure (ne lancent pas Docker)."""
import re
from pathlib import Path
import yaml

ROOT = Path(__file__).resolve().parents[1]


def docs(path):
    return [d for d in yaml.safe_load_all((ROOT / path).read_text()) if d]


def test_dockerfile_copie_des_chemins_existants():
    for name in ("python", "shiny"):
        text = (ROOT / "docker" / f"{name}.Dockerfile").read_text()
        for src in re.findall(r"^COPY\s+(\S+)\s", text, re.M):
            assert (ROOT / src).exists(), f"{name}.Dockerfile : {src} introuvable"


def test_compose_valide():
    c = yaml.safe_load((ROOT / "docker-compose.yml").read_text())
    for dockerfile in (s["build"]["dockerfile"] for s in c["services"].values() if "build" in s):
        assert (ROOT / dockerfile).exists()
    assert "3838:3838" in c["services"]["shiny"]["ports"]


def test_manifestes_kubernetes_coherents():
    all_docs = [d for f in sorted((ROOT / "kubernetes").glob("*.yaml")) for d in docs(f"kubernetes/{f.name}")]
    kinds = {d["kind"] for d in all_docs}
    assert {"Namespace", "ConfigMap", "PersistentVolumeClaim", "Job", "Deployment", "Service"} <= kinds
    deploy = next(d for d in all_docs if d["kind"] == "Deployment")
    service = next(d for d in all_docs if d["kind"] == "Service")
    assert service["spec"]["selector"] == deploy["spec"]["selector"]["matchLabels"]
    assert deploy["spec"]["template"]["metadata"]["labels"] == deploy["spec"]["selector"]["matchLabels"]
    port = deploy["spec"]["template"]["spec"]["containers"][0]["ports"][0]["containerPort"]
    assert service["spec"]["ports"][0]["targetPort"] == port == 3838
    claims = {d["metadata"]["name"] for d in all_docs if d["kind"] == "PersistentVolumeClaim"}
    for d in all_docs:
        if d["kind"] in ("Job", "Deployment"):
            for v in d["spec"]["template"]["spec"]["volumes"]:
                assert v["persistentVolumeClaim"]["claimName"] in claims


def test_jenkinsfile_references_existing_files():
    text = (ROOT / "Jenkinsfile").read_text()
    for f in re.findall(r"(?:-f )?((?:docker|kubernetes)/[\w.-]+\.(?:Dockerfile|yaml))", text):
        assert (ROOT / f).exists(), f


def test_jenkins_initialise_le_volume_avant_deployer_shiny():
    text = (ROOT / "Jenkinsfile").read_text()
    pvc = text.index("kubernetes/20-storage.yaml")
    seed = text.index("sh kubernetes/seed-results.sh")
    deploy = text.index("kubernetes/40-shiny.yaml")
    assert pvc < seed < deploy
    script = (ROOT / "kubernetes" / "seed-results.sh").read_text()
    for path in ("data/results/resultats.csv", "data/results/synthese.csv",
                 "data/processed/X501.csv", "data/processed/X-n1001-k43.csv"):
        assert path in script
    assert "chown -R 1000:1000 /data/results /data/processed" in script


def test_uid_du_job_python_aligne_sur_le_volume_kubernetes():
    text = (ROOT / "docker" / "python.Dockerfile").read_text()
    assert "useradd --uid 1000 -m vrp" in text
    job = docs("kubernetes/30-python-job.yaml")[0]
    assert job["spec"]["template"]["spec"]["securityContext"]["fsGroup"] == 1000
