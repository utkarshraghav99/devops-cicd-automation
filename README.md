# Kubernetes delivery pipeline

[![Verify](https://github.com/utkarshraghav99/devops-cicd-automation/actions/workflows/verify.yml/badge.svg?branch=main)](https://github.com/utkarshraghav99/devops-cicd-automation/actions/workflows/verify.yml)  ·  [Utkarsh Raghav · DevOps portfolio](https://github.com/utkarshraghav99/aws-to-gcp-kubernetes-migration/blob/main/PORTFOLIO.md)

**Promote a single scanned Docker image from Dev to QA using Helm.**

[Build and promotion script](pipeline.sh) · [Workflow](.github/workflows/verify.yml) · [Verified run](https://github.com/utkarshraghav99/devops-cicd-automation/actions/runs/51507381209)

```mermaid
flowchart TD
A[API tests and Helm lint] --> B[Docker build]
B --> C{Trivy scan}
C -->|Pass| D[Deploy to Dev]
C -->|Fail| E[Stop]
D --> F{Correct quote}
F -->|Yes| G[Deploy and check QA]
F -->|No| H[Roll back or uninstall]
```

**Test coverage** — GitHub Actions deployed to both namespaces in kind. Both returned `INR 120`. Jenkins uses the same script but was not exercised in this run.

One Git commit produces one image. GitHub Actions and Jenkins share the same Bash entry point. The pipeline checks the API, lints Helm, builds Docker, rejects fixable HIGH or CRITICAL findings in Trivy, then promotes the same image from dev (one replica) to QA (two).

## Try it
Open the cloned repository in VS Code. In a Linux or WSL terminal:

    python3 test_app.py
    helm template quotes chart --namespace qa --set replicas=2
    bash pipeline.sh

The first command needs only Python 3. The pipeline needs Bash, Git, Docker, kind, kubectl, Helm 3 and jq. Use an isolated runner with a disposable kubeconfig. Jenkins expects these tools on an agent labelled kind. No registry credentials are needed.

## What to inspect
In Actions → Verify, look for two INR 120 responses. Helm waits for readiness before the API server proxies a real request to each Service. A failed readiness check triggers atomic rollback on upgrade or removal on first install. A bad quote triggers a separate rollback or uninstall. The normal run uses fresh namespaces so only first installs occur. The temporary cluster is deleted on exit.

To rehearse failure locally, change the expected price in pipeline.sh to INR 121 and run again. Dev should fail and QA should never start. Restore the expected price afterward. For a scan failure inspect the package and fixed version, refresh the base image and rebuild. This lab never targets production.
