// Pipeline CI/CD. Prérequis Jenkins : plugins Pipeline, Git, Docker Pipeline ; Docker installé
// sur l'agent. Le déploiement Kubernetes est optionnel (paramètre DEPLOY).
pipeline {
  agent any
  options { timestamps(); timeout(time: 40, unit: 'MINUTES') }
  parameters {
    string(name: 'REGISTRY', defaultValue: '', description: 'Compte Docker Hub (vide = images locales)')
    booleanParam(name: 'PUSH', defaultValue: false, description: 'Pousser les images')
    booleanParam(name: 'DEPLOY', defaultValue: false, description: 'Déployer sur Kubernetes')
  }
  environment {
    TAG = "${env.BUILD_NUMBER}"
    PREFIX = "${params.REGISTRY ? params.REGISTRY + '/' : ''}"
  }
  stages {
    stage('Tests et qualité Python') {
      agent { docker { image 'python:3.12-slim'; args '-u root' } }
      steps {
        sh 'pip install -q -r requirements-dev.txt'
        sh 'flake8 python tests'
        sh 'python -m pytest -q tests --junitxml=pytest-report.xml'
      }
      post { always { junit 'pytest-report.xml' } }
    }
    stage('Construction des images') {
      steps {
        sh 'docker build -f docker/python.Dockerfile -t ${PREFIX}vrp-python:${TAG} -t ${PREFIX}vrp-python:latest .'
        sh 'docker build -f docker/shiny.Dockerfile -t ${PREFIX}vrp-shiny:${TAG} -t ${PREFIX}vrp-shiny:latest .'
      }
    }
    stage('Test des conteneurs') {
      steps {
        sh 'docker run --rm ${PREFIX}vrp-python:${TAG} python -c "import numpy, highspy, pyvrp; print(\'ok\')"'
        sh 'docker run --rm -v "$PWD/data:/data:ro" ${PREFIX}vrp-shiny:${TAG} Rscript -e "testthat::test_dir(\'/app/tests/testthat\', stop_on_failure=TRUE)"'
        sh '''
          docker rm -f vrp-smoke || true
          docker run -d --name vrp-smoke -v "$PWD/data/results:/data/results:ro" \
            -v "$PWD/data/processed:/data/processed:ro" ${PREFIX}vrp-shiny:${TAG}
          for i in $(seq 1 30); do
            docker exec vrp-smoke curl -sf http://localhost:3838 >/dev/null 2>&1 && ok=1 && break
            sleep 2
          done
          docker rm -f vrp-smoke
          test "$ok" = 1
        '''
      }
    }
    stage('Publication') {
      when { expression { params.PUSH && params.REGISTRY } }
      steps {
        withCredentials([usernamePassword(credentialsId: 'dockerhub', usernameVariable: 'U', passwordVariable: 'P')]) {
          sh 'echo "$P" | docker login -u "$U" --password-stdin'
          sh 'docker push ${PREFIX}vrp-python:${TAG} && docker push ${PREFIX}vrp-shiny:${TAG}'
        }
      }
    }
    stage('Déploiement Kubernetes') {
      when { expression { params.DEPLOY } }
      steps {
        withCredentials([file(credentialsId: 'kubeconfig', variable: 'KUBECONFIG')]) {
          sh 'kubectl apply -f kubernetes/00-namespace.yaml -f kubernetes/10-config.yaml -f kubernetes/20-storage.yaml'
          sh 'sh kubernetes/seed-results.sh'
          sh 'sed "s#image: vrp-shiny:latest#image: ${PREFIX}vrp-shiny:${TAG}#" kubernetes/40-shiny.yaml | kubectl apply -f -'
          sh 'kubectl -n vrp rollout status deployment/vrp-shiny --timeout=180s'
          sh 'kubectl -n vrp exec deploy/vrp-shiny -- test -s /data/results/synthese.csv'
        }
      }
    }
  }
  post { always { sh 'docker rm -f vrp-smoke || true' } }
}
