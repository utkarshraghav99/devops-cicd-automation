#!/usr/bin/env bash
set -euo pipefail
cluster="quotes-$$"
ctx="kind-$cluster"
image="quotes:$(git rev-parse --short HEAD)"
python3 test_app.py
helm lint chart
docker build -t "$image" .
docker save "$image" -o quotes.tar
trap 'rm -f quotes.tar' EXIT
docker run --rm -v "$PWD/quotes.tar:/quotes.tar:ro" aquasec/trivy:latest image --input /quotes.tar --severity CRITICAL,HIGH --ignore-unfixed --exit-code 1
rm -f quotes.tar
kind create cluster --name "$cluster" --wait 120s
trap 'kind delete cluster --name "$cluster"' EXIT
kind load docker-image "$image" --name "$cluster"
for ns in dev qa; do
  h=(helm --kube-context "$ctx" -n "$ns")
  replicas=1
  if [[ $ns == qa ]]; then replicas=2; fi
  "${h[@]}" upgrade --install quotes chart --create-namespace --atomic --timeout 2m \
    --set-string image="$image" --set replicas="$replicas"
  if ! kubectl --context "$ctx" -n "$ns" get --raw \
      "/api/v1/namespaces/$ns/services/quotes:80/proxy/quote" | grep -Fx 'INR 120'; then
    if "${h[@]}" history quotes -o json | jq -e 'length > 1'; then
      "${h[@]}" rollback quotes 0 --wait
    else
      "${h[@]}" uninstall quotes
    fi
    exit 1
  fi
done
