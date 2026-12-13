#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
k=(kubectl --context lab4 -n lab4)

kubectl --context lab4 get nodes
docker build -t lab2-app:1.0 .
minikube -p lab4 image load lab2-app:1.0 --daemon --overwrite=true

kubectl --context lab4 apply -f k8s/namespace.yaml

if [[ -z $("${k[@]}" get secret postgres-auth --ignore-not-found -o name) ]]; then
    "${k[@]}" create secret generic postgres-auth \
        --from-literal=POSTGRES_USER=labuser \
        --from-literal=POSTGRES_DB=labdb \
        --from-literal=POSTGRES_PASSWORD="$(openssl rand -hex 24)"
fi

"${k[@]}" apply -f k8s/network-policies.yaml
"${k[@]}" apply -f k8s/postgres.yaml
"${k[@]}" rollout status statefulset/db --timeout=300s

"${k[@]}" apply -f k8s/app.yaml
"${k[@]}" rollout restart deployment/app
"${k[@]}" rollout status deployment/app --timeout=180s

"${k[@]}" apply -f k8s/nginx.yaml
"${k[@]}" rollout restart deployment/nginx
"${k[@]}" rollout status deployment/nginx --timeout=180s

"${k[@]}" get pods,deployments,statefulsets,services,pvc,networkpolicies
