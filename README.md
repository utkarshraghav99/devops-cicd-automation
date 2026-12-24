# Quote service delivery pipeline
One Git commit produces one image. GitHub Actions and Jenkins share the same Bash entry point. The pipeline checks the API, lints Helm, builds Docker, rejects fixable HIGH or CRITICAL findings in Trivy, then promotes the same image from dev (one replica) to QA (two).

## Try it
Open the cloned repository in VS Code. In a Linux or WSL terminal:

    python3 test_app.py
    helm template quotes chart --namespace qa --set replicas=2
    bash pipeline.sh

The first command needs only Python 3. The pipeline needs Bash, Git, Docker, Trivy, kind, kubectl, Helm 3 and jq. Use an isolated runner with a disposable kubeconfig. Jenkins expects these tools on an agent labelled kind. No registry credentials are needed.

## What to inspect
In Actions → Verify, look for two INR 120 responses. Helm waits for readiness before the API server proxies a real request to each Service. A failed readiness check triggers atomic rollback on upgrade or removal on first install. A bad quote triggers a separate rollback or uninstall. The normal run uses fresh namespaces so only first installs occur. The temporary cluster is deleted on exit.

To rehearse failure locally, change the expected price in pipeline.sh to INR 121 and run again. Dev should fail and QA should never start. Restore the expected price afterward. For a scan failure inspect the package and fixed version, refresh the base image and rebuild. This lab never targets production.
