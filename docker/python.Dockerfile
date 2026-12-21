# Image des calculs Python. Construire depuis la racine du projet :
#   docker build -f docker/python.Dockerfile -t vrp-python .
FROM python:3.12-slim AS base
ENV PYTHONUNBUFFERED=1 PIP_NO_CACHE_DIR=1
WORKDIR /app
COPY requirements.txt .
RUN pip install -r requirements.txt
COPY python ./python
COPY tests ./tests
COPY setup.cfg .
COPY data/raw ./data/raw
# Utilisateur non administrateur
RUN useradd --uid 1000 -m vrp && mkdir -p data/results data/processed && chown -R vrp /app
USER vrp
WORKDIR /app/python
CMD ["python", "main.py", "--help"]

# Les tests d'infrastructure utilisent PyYAML ; ces outils restent hors de l'image d'exécution.
FROM base AS test
USER root
COPY requirements-dev.txt /app/requirements-dev.txt
RUN pip install -r /app/requirements-dev.txt
COPY docker/ /app/docker/
COPY docker-compose.yml Jenkinsfile /app/
COPY kubernetes/ /app/kubernetes/
COPY shiny/ /app/shiny/
USER vrp

# Garder l'image standard comme cible par défaut pour les builds sans --target.
FROM base AS runtime
