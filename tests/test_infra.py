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
    assert "kubectl -n vrp exec deploy/vrp-shiny -- test -s /data/results/synthese.csv" in text

    script = (ROOT / "kubernetes" / "seed-results.sh").read_text()
    for path in ("data/results/resultats.csv", "data/results/synthese.csv",
                 "data/processed/X501.csv", "data/processed/X-n1001-k43.csv"):
        assert path in script
    assert 'RESULTS_SUBPATH="results-kubernetes"' in script
    assert 'PROCESSED_SUBPATH="processed-kubernetes"' in script
    assert 'chown -R 1000:1000 "$TARGET_RESULTS" "$TARGET_PROCESSED"' in script

    job = docs("kubernetes/30-python-job.yaml")[0]
    shiny_deploy = next(d for d in docs("kubernetes/40-shiny.yaml") if d["kind"] == "Deployment")
    job_subpaths = {m["subPath"] for m in job["spec"]["template"]["spec"]["containers"][0]["volumeMounts"]}
    shiny_subpaths = {m["subPath"] for m in shiny_deploy["spec"]["template"]["spec"]["containers"][0]["volumeMounts"]}
    assert job_subpaths == shiny_subpaths == {"results-kubernetes", "processed-kubernetes"}


def test_uid_du_job_python_aligne_sur_le_volume_kubernetes():
    text = (ROOT / "docker" / "python.Dockerfile").read_text()
    assert "useradd --uid 1000 -m vrp" in text
    job = docs("kubernetes/30-python-job.yaml")[0]
    assert job["spec"]["template"]["spec"]["securityContext"]["fsGroup"] == 1000


def test_render_dockerfile_et_blueprint_coherents():
    dockerfile = ROOT / "docker" / "shiny.render.Dockerfile"
    assert dockerfile.exists()
    text = dockerfile.read_text(encoding="utf-8")

    for src in re.findall(r"^COPY\s+(\S+)\s", text, re.M):
        assert (ROOT / src).exists(), f"shiny.render.Dockerfile : {src} introuvable"

    assert "COPY data/results /data/results" in text
    assert "COPY data/processed /data/processed" in text
    assert "0.0.0.0" in text
    assert "Sys.getenv('PORT'" in text
    assert "USER vrp" in text
    assert "p3m.dev" in text

    dockerignore_lines = {
        line.strip()
        for line in (ROOT / ".dockerignore").read_text(encoding="utf-8").splitlines()
        if line.strip() and not line.strip().startswith("#")
    }
    assert "data/results" not in dockerignore_lines
    assert "data/processed" not in dockerignore_lines

    blueprint = yaml.safe_load((ROOT / "render.yaml").read_text(encoding="utf-8"))
    service = blueprint["services"][0]
    assert service["runtime"] == "docker"
    assert (ROOT / service["dockerfilePath"].lstrip("./")).resolve() == dockerfile.resolve()
    env_keys = {e["key"]: e["value"] for e in service["envVars"]}
    assert env_keys["VRP_RESULTS_DIR"] == "/data/results"
    assert env_keys["VRP_PROCESSED_DIR"] == "/data/processed"

