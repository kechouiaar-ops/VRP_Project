# Image du dashboard R Shiny :  docker build -f docker/shiny.Dockerfile -t vrp-shiny .
FROM rocker/r-ver:4.4.1
COPY shiny/requirements-r.txt /tmp/requirements-r.txt
RUN install2.r --error --skipinstalled $(tr -d '\r' < /tmp/requirements-r.txt) \
    && rm -rf /tmp/downloaded_packages /tmp/requirements-r.txt
WORKDIR /app
COPY shiny/ /app/
# Les résultats arrivent par un volume monté sur /data (jamais copiés dans l'image).
ENV VRP_RESULTS_DIR=/data/results VRP_PROCESSED_DIR=/data/processed
EXPOSE 3838
CMD ["R", "-e", "shiny::runApp('/app', host = '0.0.0.0', port = 3838)"]
