#!/usr/bin/env bash
set -euo pipefail
tmp=$(mktemp -d)
export KUBECONFIG="$tmp/config"
cluster="quotes-$$"
cleanup() {
  if [[ -s $KUBECONFIG ]]; then kind delete cluster --name "$cluster" || true; fi
  rm -rf "$tmp"
}
trap cleanup EXIT
ctx="kind-$cluster"
image="quotes:$(git rev-parse --short HEAD)"
python3 test_app.py
helm lint chart
docker build -t "$image" .
docker save "$image" -o "$tmp/quotes.tar"
docker run --rm -v "$tmp/quotes.tar:/quotes.tar:ro" aquasec/trivy:latest image --input /quotes.tar --severity CRITICAL,HIGH --ignore-unfixed --exit-code 1
rm -f "$tmp/quotes.tar"
kind create cluster --name "$cluster" --wait 120s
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
