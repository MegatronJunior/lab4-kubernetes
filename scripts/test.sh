#!/usr/bin/env bash
set -euo pipefail

k=(kubectl --context lab4 -n lab4)

"${k[@]}" get pods,deployments,statefulsets,services,pvc

"${k[@]}" run "http-check-$$" --image=curlimages/curl:8.12.1 \
    --restart=Never --attach --rm -i --pod-running-timeout=180s --command -- \
    sh -ec 'curl -fsSi --max-time 10 http://nginx/; printf "\n"; curl -fsSi --max-time 10 http://nginx/health'

"${k[@]}" exec deployment/app -- python -c 'import socket; socket.create_connection(("db", 5432), timeout=5).close(); print("PostgreSQL: TCP connection OK")'
