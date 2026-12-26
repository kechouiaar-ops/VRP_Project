# Image de production pour Render :
#   docker build -f docker/shiny.render.Dockerfile -t vrp-shiny-render .
FROM rocker/r-ver:4.4.1

# Dépendances système nécessaires aux paquets R binaires (curl, ssl, xml2)
RUN apt-get update && apt-get install -y --no-install-recommends \
    libcurl4-openssl-dev \
    libssl-dev \
    libxml2-dev \
    && rm -rf /var/lib/apt/lists/*

COPY shiny/requirements-r.txt /tmp/requirements-r.txt

# Installation via paquets binaires précompilés (Posit Public Package Manager, Ubuntu 24.04 Noble)
# pour réduire le temps de build et éviter les pics mémoire sur l'offre gratuite Render.
RUN install2.r --error \
    --repos https://p3m.dev/cran/__linux__/noble/latest \
    $(tr -d '\r' < /tmp/requirements-r.txt) \
    && rm -rf /tmp/downloaded_packages /tmp/requirements-r.txt

WORKDIR /app
COPY shiny/ /app/
COPY data/results /data/results
COPY data/processed /data/processed

# Utilisateur non-root pour l'exécution en production
RUN useradd --uid 1000 -m vrp \
    && chown -R vrp:vrp /app /data

USER vrp

ENV VRP_RESULTS_DIR=/data/results \
    VRP_PROCESSED_DIR=/data/processed \
    PORT=3838

EXPOSE 3838

CMD ["sh", "-c", "R -e \"shiny::runApp('/app', host = '0.0.0.0', port = as.integer(Sys.getenv('PORT', '3838')))\""]
