#!/bin/sh
# Copie vos résultats locaux dans le volume (évite de relancer 45 min de calculs et garde
# les mêmes chiffres que le rapport). À lancer depuis la racine, après 20-storage.yaml.
set -e

test -f data/results/resultats.csv
test -f data/results/synthese.csv
test -f data/processed/X501.csv
test -f data/processed/X-n1001-k43.csv

cleanup() {
  kubectl -n vrp delete pod seed --ignore-not-found --wait=true --timeout=120s || true
}
trap cleanup EXIT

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
kubectl -n vrp exec seed -- mkdir -p /data/results /data/processed
kubectl -n vrp cp data/results seed:/data/ -c seed
kubectl -n vrp cp data/processed seed:/data/ -c seed
kubectl -n vrp exec seed -- chown -R 1000:1000 /data/results /data/processed
