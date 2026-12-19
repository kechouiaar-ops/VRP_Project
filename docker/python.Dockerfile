# Image des calculs Python. Construire depuis la racine du projet :
#   docker build -f docker/python.Dockerfile -t vrp-python .
FROM python:3.12-slim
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
CMD ["python", "main.py", "summary"]
