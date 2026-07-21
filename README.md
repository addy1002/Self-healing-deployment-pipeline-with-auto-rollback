# Self-Healing Deployment Pipeline with Auto-Rollback

A Kubernetes deployment pipeline on AWS EKS that automatically detects unhealthy releases and rolls back to the last stable version — without any manual intervention.

## Problem

Traditional CI/CD pipelines deploy new code without verifying it's actually healthy post-deployment. A broken release can stay live until someone manually notices and rolls it back — causing avoidable downtime and requiring on-call intervention.

## Solution

This pipeline validates deployment health automatically after every release using Kubernetes readiness/liveness probes plus an external health-check script. If the new version fails its health check, the pipeline instantly triggers `kubectl rollout undo` — reverting to the last stable version in seconds.

## Architecture

```
Code push (GitHub)
   → GitHub Actions (build + test)
   → Docker image build → push to DockerHub
   → EKS cluster (provisioned via Terraform + eksctl)
   → Rolling deployment (kubectl set image)
   → Automated health check (curl /health endpoint)
   → Health check PASS  → deployment marked successful
   → Health check FAIL  → automatic rollback (kubectl rollout undo)
   → Verification that app is healthy post-rollback
```

## Tech Stack

| Layer | Tool |
|---|---|
| IaC | Terraform (VPC, EKS via eksctl) |
| Containerization | Docker (Python Flask app) |
| Orchestration | Kubernetes (Deployment, Service, readiness/liveness probes) |
| CI/CD | GitHub Actions |
| Rollback Logic | Bash health-check + rollback script |
| Cloud | AWS (EKS, EC2, ELB) |

## Project Structure

```
self-healing-deployment/
├── app.py                          # Flask app with /health endpoint
├── Dockerfile                      # Multi-stage container build
├── deployment.yaml                 # K8s Deployment with probes
├── service.yaml                    # K8s LoadBalancer Service
├── health-check-rollback.sh        # Core rollback logic
├── terraform/
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   └── terraform.tfvars.example
└── .github/workflows/
    └── deploy.yml                  # CI/CD pipeline
```

## How It Works

1. **Deploy**: `kubectl set image` pushes the new container image to the running deployment.
2. **Rollout wait**: `kubectl rollout status` waits for the new pod to become ready (bounded by `readinessProbe`).
3. **Health verification**: The script independently curls the live `/health` endpoint through the LoadBalancer — proving the app is reachable and healthy from outside the cluster, not just "ready" from Kubernetes' internal view.
4. **Auto-rollback**: If either step fails, `kubectl rollout undo` reverts to the last stable ReplicaSet automatically. No human has to notice or act.

## Demo

**Scenario**: A buggy version (`v2`) is deployed where `/health` intentionally returns `500 Internal Server Error`.

```
Waiting for rollout to complete...
Waiting for deployment "shd-app" rollout to finish: 0 of 1 updated replicas are available...
error: timed out waiting for the condition
Rollout failed/stuck - rolling back
deployment.apps/shd-app rolled back
```

Post-rollback verification confirms the app is serving the last known-good version again within seconds — with zero manual intervention.

## How to Run

### 1. Provision infrastructure
```bash
cd terraform
terraform init
terraform apply
```

### 2. Deploy the app manually (first time)
```bash
docker build -t <your-dockerhub-username>/shd-app:v1 .
docker push <your-dockerhub-username>/shd-app:v1
kubectl apply -f deployment.yaml
kubectl apply -f service.yaml
```

### 3. Enable automated CI/CD
Push to `main` — GitHub Actions handles build → deploy → health-check → rollback (if needed) automatically. Requires these repo secrets:

| Secret | Description |
|---|---|
| `DOCKERHUB_USERNAME` | DockerHub account username |
| `DOCKERHUB_TOKEN` | DockerHub access token |
| `AWS_ACCESS_KEY_ID` | IAM user access key |
| `AWS_SECRET_ACCESS_KEY` | IAM user secret key |

### 4. Test the rollback yourself
```bash
# break the health endpoint intentionally in app.py, then:
docker build -t <your-dockerhub-username>/shd-app:v2 .
docker push <your-dockerhub-username>/shd-app:v2
kubectl set image deployment/shd-app shd-app=<your-dockerhub-username>/shd-app:v2
./health-check-rollback.sh
```

## Key Learnings

- Implemented Kubernetes `readinessProbe`/`livenessProbe` as the first line of defense against bad deployments.
- Built an independent, external health-check layer (not just relying on Kubernetes' internal pod status) to validate real user-facing availability.
- Automated a production-grade safety pattern (auto-rollback) that reduces Mean Time To Recovery (MTTR) from minutes of manual triage to seconds of scripted response.
- Debugged real EKS constraints during setup: AWS Free Tier instance-type restrictions and the `t3.micro` max-pods-per-node ENI limit, resolved by scaling the node group.

## Future Improvements

- Replace the bash script with a Jenkins/GitHub Actions native health-gate stage.
- Add Slack/Email notification on both success and rollback events.
- Add Prometheus + Grafana for visual MTTR tracking.

##Screenshots

<img width="1470" height="118" alt="Screenshot 2026-07-21 at 3 03 31 PM" src="https://github.com/user-attachments/assets/4ed666e2-14c9-4113-ab70-252db107e655" />
<img width="1470" height="184" alt="Screenshot 2026-07-21 at 3 03 51 PM" src="https://github.com/user-attachments/assets/1218d0c4-275a-431f-8d15-3e9790b07193" />
<img width="1463" height="222" alt="Screenshot 2026-07-21 at 3 05 51 PM" src="https://github.com/user-attachments/assets/00395080-ad83-41fc-a1a3-ffcb4336f62e" />
<img width="1470" height="889" alt="Screenshot 2026-07-21 at 3 10 23 PM" src="https://github.com/user-attachments/assets/645d3013-3809-4640-9b9f-bb52529ca49c" />
<img width="689" height="411" alt="Screenshot 2026-07-21 at 3 14 04 PM" src="https://github.com/user-attachments/assets/6686ca63-0be2-477b-9009-b3e830258465" />






