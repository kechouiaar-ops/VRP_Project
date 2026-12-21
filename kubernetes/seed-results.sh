#!/bin/sh
# Initialise les sous-dossiers Kubernetes du PVC vrp-data avec les résultats locaux,
# sans écraser des données déjà présentes. À lancer depuis la racine, après 20-storage.yaml.
set -eu

RESULTS_SUBPATH="results-kubernetes"
PROCESSED_SUBPATH="processed-kubernetes"
TARGET_RESULTS="/data/${RESULTS_SUBPATH}"
TARGET_PROCESSED="/data/${PROCESSED_SUBPATH}"

for f in \
  data/results/resultats.csv \
  data/results/synthese.csv \
  data/processed/X501.csv \
  data/processed/X-n1001-k43.csv
do
  if [ ! -f "$f" ]; then
    echo "[seed] ERREUR : fichier source introuvable : $f" >&2
    exit 1
  fi
done

cleanup() {
  kubectl -n vrp delete pod seed --ignore-not-found --wait=true --timeout=120s || true
}
trap cleanup EXIT

echo "[seed] Création du pod temporaire seed..."
kubectl -n vrp apply -f - <<'POD'
apiVersion: v1
kind: Pod
metadata: { name: seed, namespace: vrp }
spec:
  restartPolicy: Never
  containers:
    - name: seed
      image: busybox:1.36
      command: ["sleep", "600"]
      volumeMounts: [{ name: data, mountPath: /data }]
  volumes: [{ name: data, persistentVolumeClaim: { claimName: vrp-data } }]
POD

kubectl -n vrp wait --for=condition=Ready pod/seed --timeout=120s
kubectl -n vrp exec seed -- mkdir -p "$TARGET_RESULTS" "$TARGET_PROCESSED"

if kubectl -n vrp exec seed -- test -e "$TARGET_RESULTS/resultats.csv" || \
   kubectl -n vrp exec seed -- test -e "$TARGET_RESULTS/synthese.csv"; then
  echo "[seed] $TARGET_RESULTS contient déjà des résultats : copie ignorée (aucun écrasement)."
else
  echo "[seed] Copie de data/results vers $TARGET_RESULTS..."
  tar -C data/results -cf - . | kubectl -n vrp exec -i seed -- tar -xf - -C "$TARGET_RESULTS"
fi

if kubectl -n vrp exec seed -- test -e "$TARGET_PROCESSED/X501.csv" || \
   kubectl -n vrp exec seed -- test -e "$TARGET_PROCESSED/X-n1001-k43.csv"; then
  echo "[seed] $TARGET_PROCESSED contient déjà des données : copie ignorée (aucun écrasement)."
else
  echo "[seed] Copie de data/processed vers $TARGET_PROCESSED..."
  tar -C data/processed -cf - . | kubectl -n vrp exec -i seed -- tar -xf - -C "$TARGET_PROCESSED"
fi

echo "[seed] Application des permissions UID/GID 1000 sur $TARGET_RESULTS et $TARGET_PROCESSED..."
kubectl -n vrp exec seed -- chown -R 1000:1000 "$TARGET_RESULTS" "$TARGET_PROCESSED"
echo "[seed] Initialisation terminée."
