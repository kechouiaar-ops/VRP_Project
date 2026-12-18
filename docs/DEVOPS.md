# GitHub, Docker, Jenkins, Kubernetes

Statut de ce que l'équipe a testé : **rien n'est validé tant que vous n'avez pas coché la dernière colonne.**
Les fichiers ont été vérifiés statiquement (tests/test_infra.py), pas exécutés.

## 1. GitHub (15 min)
```bash
git init && git add . && git commit -m "Projet VRP : socle Python et dashboard"
git branch -M main
git remote add origin https://github.com/<compte>/vrp-project.git
git push -u origin main
```
Branches : `main` (stable, protégée), `feature/<sujet>` par personne (python, shiny, devops).
Flux : `git switch -c feature/rapport` → commits → push → pull request vers `main` → relecture par un autre membre → fusion.
Dans GitHub : Settings → Branches → exiger une pull request avant fusion.
Les résultats (`data/results`) sont versionnés pour que Jenkins et Docker voient les mêmes chiffres que le rapport.

## 2. Docker
```bash
docker compose build
docker compose run --rm python-tests         # lance les tests dans le conteneur
docker compose up shiny                               # http://localhost:3838
```
Docker Desktop est gratuit pour les étudiants (conditions : https://docs.docker.com/subscription/desktop-license/).
Sous Windows, activez WSL 2. Les calculs relus dans un conteneur peuvent donner des temps différents de votre machine : citez la machine utilisée.

## 3. Jenkins
```bash
docker run -d --name jenkins -p 8080:8080 -p 50000:50000 \
  -v jenkins_home:/var/jenkins_home -v /var/run/docker.sock:/var/run/docker.sock jenkins/jenkins:lts-jdk17
docker exec -u root jenkins sh -c "apt-get update && apt-get install -y docker.io"
docker logs jenkins        # mot de passe initial
```
1. http://localhost:8080 → plugins suggérés, puis installer **Docker Pipeline**.
2. Nouveau job → *Pipeline* → « Pipeline script from SCM » → URL du dépôt GitHub, branche `main`, chemin `Jenkinsfile`.
3. Credentials (seulement pour PUSH/DEPLOY) : `dockerhub` (utilisateur et mot de passe) et `kubeconfig` (fichier).
4. *Build with Parameters*. Premier essai : tous les paramètres par défaut (tests, qualité, images, test des conteneurs).
Le montage de `docker.sock` donne à Jenkins le contrôle de Docker : acceptable pour un projet pédagogique, pas en production.
Déclenchement automatique : webhook GitHub (nécessite un Jenkins accessible depuis Internet) ou « Poll SCM » `H/5 * * * *`.

## 4. Kubernetes local (Minikube)
```bash
minikube start --cpus=2 --memory=4g
eval $(minikube docker-env)                     # Windows PowerShell : minikube docker-env | Invoke-Expression
docker build -f docker/python.Dockerfile -t vrp-python:latest .
docker build -f docker/shiny.Dockerfile  -t vrp-shiny:latest .
kubectl apply -f kubernetes/00-namespace.yaml -f kubernetes/10-config.yaml -f kubernetes/20-storage.yaml
./kubernetes/seed-results.sh                    # copie vos résultats locaux (rapide)
kubectl apply -f kubernetes/40-shiny.yaml
kubectl -n vrp get pods                         # attendre Running 1/1
minikube service vrp-shiny -n vrp --url         # ouvrir l'adresse affichée
```
Variante : au lieu de `seed-results.sh`, `kubectl apply -f kubernetes/30-python-job.yaml` recalcule tout (~45 min) et les chiffres changeront.
Passage à l'échelle : `kubectl -n vrp scale deployment vrp-shiny --replicas=3` (l'affinité de session est déjà configurée).
Vérifications : `kubectl -n vrp logs deploy/vrp-shiny`, `kubectl -n vrp describe pod <nom>`, `kubectl -n vrp get pvc`.

## 5. Erreurs fréquentes
| Symptôme | Cause et solution |
|---|---|
| `ErrImagePull` dans Minikube | Images construites hors de `minikube docker-env`. Refaire l'étape. |
| Shiny affiche « Fichier introuvable » | Volume vide : lancer `seed-results.sh` ou le Job, puis recharger la page. |
| Pod Shiny `Pending` | PVC non lié ou ressources insuffisantes : `kubectl describe pod`. |
| `permission denied` sur `docker.sock` dans Jenkins | Installer docker.io dans le conteneur Jenkins et redémarrer. |
| Test `test_shiny_contract` échoue | `data/results` absent : lancer `python main.py run` ou récupérer les résultats du dépôt. |
| Build Shiny très long | Première compilation des paquets R : normal, mis en cache ensuite. |

## 6. Différences à savoir expliquer
- **CI** : à chaque changement, on construit et on teste automatiquement (ici : flake8, pytest, build des images).
- **CD** : on livre automatiquement ce qui a passé la CI (ici : push des images et déploiement Kubernetes, optionnels).
- **Docker** : emballe une application et ses dépendances dans une image exécutable partout.
- **Kubernetes** : lance et supervise ces conteneurs sur un ou plusieurs ordinateurs (relance, réplication, réseau, stockage).
- **MLOps** : pratiques de cycle de vie des modèles de Machine Learning. **Ce projet n'entraîne aucun modèle.**
  Formulation honnête pour le rapport : « démarche d'industrialisation et d'automatisation des expérimentations d'optimisation,
  inspirée des pratiques MLOps (reproductibilité, tests automatiques, conteneurisation, déploiement) ».
