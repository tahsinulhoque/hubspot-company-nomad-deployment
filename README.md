# HubSpot Company - Nomad Deployment

A deployment-focused implementation of the HubSpot Company Extraction Service using Docker, HashiCorp Nomad, Consul service discovery, and GitHub Actions CI/CD.

**Project:** HubSpot Company — Nomad Deployment  
**Docker Hub image:** `tahsinuldev/hubspot-company-nomad-deployment:staging-v2`

## Project Overview

This project automates the build, image publishing, and deployment of the HubSpot Company application to a single-node Nomad environment. GitHub Actions runs on a self-hosted Linux runner in WSL Ubuntu, builds the staging Docker image, pushes it to Docker Hub, and submits the Nomad job specification for deployment.

### Technology Stack

- **Application:** Flask served by Gunicorn
- **Containerization:** Docker
- **Container build file:** `docker/Dockerfile.staging`
- **Orchestration:** HashiCorp Nomad (single-node)
- **Service discovery and health checks:** HashiCorp Consul
- **CI/CD:** GitHub Actions
- **CI/CD execution environment:** Self-hosted Linux runner on WSL Ubuntu
- **Image registry:** Docker Hub
- **Database:** PostgreSQL running externally in Docker Desktop

## Architecture Diagram

The diagram below shows the implemented deployment flow, including the GitHub Actions self-hosted runner, Docker Hub image publishing, Nomad deployment, Consul registration and health checks, Consul DNS discovery, and the external PostgreSQL database.

![HubSpot Company Nomad Deployment Architecture](screenshots/HubSpot%20Nomad%20Deployment%20Architecture.png)

## Deployment Flow

1. The developer pushes application or deployment changes to the GitHub repository's `main` branch.
2. GitHub Actions assigns the workflow to the online self-hosted runner running in WSL Ubuntu.
3. The runner checks out the repository and builds the Docker image using `docker/Dockerfile.staging`.
4. The runner authenticates to Docker Hub and pushes the image with the `staging-v2` tag and the Git commit SHA tag.
5. The workflow submits `nomad/hubspot-company.nomad.hcl` to the Nomad API.
6. Nomad schedules and runs the application container using the configured resource limits and static port.
7. Nomad registers the application service with Consul.
8. Consul performs the configured HTTP health check and makes the service discoverable through Consul DNS.

## Repository Structure

Relevant deployment files and folders:

```text
.
├── .github/
│   └── workflows/
│       └── nomad-deploy.yml
├── docker/
│   └── Dockerfile.staging
├── nomad/
│   └── hubspot-company.nomad.hcl
├── monitoring/
│   ├── grafana.nomad.hcl
│   ├── loki.nomad.hcl
│   ├── node-exporter.nomad.hcl
│   ├── prometheus.nomad.hcl
│   └── ship_hubspot_logs.py
├── screenshots/
│   ├── HubSpot Nomad Deployment Architecture.png
│   └── nomad-monitoring-dashboard.png
└── README.md
```

The application source code and its supporting directories are retained in the repository.

## Docker Image

The staging image is built from:

```text
docker/Dockerfile.staging
```

The image is published to Docker Hub using these tags:

```text
tahsinuldev/hubspot-company-nomad-deployment:staging-v2
tahsinuldev/hubspot-company-nomad-deployment:<github-commit-sha>
```

The Nomad job currently uses the `staging-v2` image tag and is configured with `force_pull = true` so the client pulls the configured image during deployment.

## Nomad and Consul Environment

The deployment uses the existing single-node Nomad and Consul agents running in WSL Ubuntu.

### Web interfaces

- **Nomad UI:** `http://127.0.0.1:4646/ui`
- **Consul UI:** `http://127.0.0.1:8500/ui`

### Environment verification

Run these commands from Windows PowerShell:

```powershell
wsl -e bash -lc "nomad node status"
wsl -e bash -lc "nomad server members"
wsl -e bash -lc "consul members"
```

## Nomad Job Specification

The job specification is stored at:

```text
nomad/hubspot-company.nomad.hcl
```

The job configuration includes:

| Configuration | Value |
|---|---|
| Job name | `hubspot-company` |
| Datacenter | `dc1` |
| Job type | `service` |
| Task group count | `1` |
| Task driver | Docker |
| Static host port | `5104` |
| Container port | `5104` |
| CPU reservation | `500 MHz` |
| Memory reservation | `768 MiB` |
| Consul service name | `hubspot-company` |
| Health check type | HTTP |
| Health check path | `/scan/health` |
| Health check interval | `10s` |
| Health check timeout | `2s` |

### Validate and submit the job

The following example uses the repository's current Windows location mounted inside WSL. Update the path if the repository is stored elsewhere.

```powershell
wsl -e bash -lc "nomad job validate /mnt/c/Users/DCL/Desktop/hubspot-company-nomad-deployment/nomad/hubspot-company.nomad.hcl"
wsl -e bash -lc "nomad job run /mnt/c/Users/DCL/Desktop/hubspot-company-nomad-deployment/nomad/hubspot-company.nomad.hcl"
```

Check the job status:

```powershell
wsl -e bash -lc "nomad job status hubspot-company"
```

Inspect a specific allocation:

```powershell
wsl -e bash -lc "nomad alloc status <allocation-id>"
```

## Consul Service Registration and Health Checks

Nomad registers the `hubspot-company` service with Consul. The service is registered on port `5104`, and Consul checks the application's `/scan/health` endpoint over HTTP.

List registered services:

```powershell
wsl -e bash -lc "consul catalog services"
```

Inspect the service health:

```powershell
wsl -e bash -lc "curl -s 'http://127.0.0.1:8500/v1/health/service/hubspot-company?passing=false'"
```

A successful check reports `passing` and an HTTP response of `200 OK`.

## Consul DNS Discovery

The service is discoverable through the Consul DNS name:

```text
hubspot-company.service.consul
```

Query the Consul DNS server from WSL:

```bash
dig @127.0.0.1 -p 8600 hubspot-company.service.consul
```

The verified DNS lookup returned the current application allocation address. Allocation IP addresses may change when Nomad replaces or reschedules an allocation, so treat observed addresses as runtime values rather than fixed configuration.

## Application Health Endpoint

The application health endpoint is:

```text
http://<allocation-address>:5104/scan/health
```

The endpoint was verified from WSL and returned:

- **HTTP status:** `200 OK`
- **Application status:** `healthy`
- **Database status:** `healthy`
- **Service name:** `HubSpot Extraction Service`
- **Application version reported by the endpoint:** `2.0.0`

To test the current allocation, obtain its current address from Nomad and run:

```powershell
wsl -e bash -lc "curl -i http://<allocation-address>:5104/scan/health"
```

The allocation address used during verification was `172.23.28.192`; it is not guaranteed to remain the same after a reschedule or redeployment.

## GitHub Actions CI/CD

The workflow is stored at:

```text
.github/workflows/nomad-deploy.yml
```

It is configured to run on pushes to the `main` branch and supports manual execution through `workflow_dispatch`.

### Pipeline stages

1. Checkout repository.
2. Set up Docker Buildx.
3. Log in to Docker Hub.
4. Build the staging image using `docker/Dockerfile.staging`.
5. Push the `staging-v2` and commit-SHA image tags to Docker Hub.
6. Validate the Nomad job specification.
7. Deploy the Nomad job using `nomad/hubspot-company.nomad.hcl`.
8. Verify the Nomad job status.

### Required GitHub repository secrets

Configure the following under **Repository → Settings → Secrets and variables → Actions**:

| Secret name | Value |
|---|---|
| `DOCKERHUB_USERNAME` | `tahsinuldev` |
| `DOCKERHUB_TOKEN` | Docker Hub access token with repository read/write permissions |

The secret names must match the references in the workflow exactly. Do not commit access tokens, passwords, or other credentials to the repository.

### Self-hosted runner

The configured runner name is:

```text
hubspot-nomad-runner
```

It runs on WSL Ubuntu and provides the environment used by the workflow to build and push the image and submit the Nomad deployment.

Start the runner from WSL Ubuntu:

```bash
cd ~/actions-runner
./run.sh
```

Keep the runner process running while GitHub Actions jobs need it. GitHub should show the runner as `Idle` when it is online and waiting for a job.

The runner environment must have access to Docker Engine, the Nomad CLI, and the running Nomad agent.

## External PostgreSQL Database

The PostgreSQL database used by the application runs in Docker Desktop outside the Nomad-managed application allocation. The application container connects to it using:

```text
host.docker.internal:5432
```

The database connection is supplied to the application through the `DATABASE_URL` environment variable in the Nomad job configuration. Keep database credentials out of source control and use secure secret handling for any real deployment.

## CI/CD and Deployment Results

The GitHub Actions workflow is configured as **Build, Push & Deploy**. A successful run should be confirmed in the repository's Actions tab after the latest workflow changes are pushed.

The successful workflow run included:

- Checkout Repository
- Set up Docker Buildx
- Login to Docker Hub
- Build and Push Docker Image
- Deploy to Nomad
- Verify Nomad Deployment

The Nomad job status reported:

| Deployment item | Verified result |
|---|---|
| Job status | `running` |
| Deployment status | `successful` |
| Desired allocations | `1` |
| Healthy allocations | `1` |
| Unhealthy allocations | `0` |
| Active allocation at an earlier verification | Runtime allocation ID; retrieve the current ID with `nomad job status hubspot-company` |

The allocation ID and IP address are runtime values and may change after subsequent deployments.

## Acceptance Criteria Verification

| # | Acceptance criterion | Verification |
|---:|---|---|
| 1 | GitHub Actions CI/CD pipeline automates deployment to Nomad | Successful `Build, Push & Deploy` workflow |
| 2 | Nomad job specification for the application | `nomad/hubspot-company.nomad.hcl` validated and submitted |
| 3 | CPU and memory resource constraints | `500 MHz` CPU and `768 MiB` memory configured |
| 4 | Service health checks | HTTP check on `/scan/health`, interval `10s`, timeout `2s` |
| 5 | Consul service registration | `hubspot-company` registered with Consul |
| 6 | Static port allocation | Static port `5104` configured |
| 7 | Service discoverable via Consul DNS | `hubspot-company.service.consul` DNS lookup verified |
| 8 | Prometheus deployed and scraping infrastructure/application metrics | Prometheus job deployed; all five configured targets verified `up` |
| 9 | Grafana deployed with Prometheus data source and monitoring dashboard | CPU, memory and service-health panels configured |
| 10 | Loki deployed and application logs collected | Loki job deployed; HubSpot logs forwarded by `monitoring/ship_hubspot_logs.py` |
| 11 | Grafana Loki logs dashboard | HubSpot application logs and log-volume panels configured |

## Evidence Screenshots

Store actual project screenshots in the `screenshots/` directory. Suggested evidence filenames:

```text
screenshots/
├── HubSpot Nomad Deployment Architecture.png
├── nomad-ui.png
├── nomad-clients.png
├── consul-ui.png
├── consul-nodes.png
├── nomad-deployment-success.png
├── consul-health-check-passing.png
└── application-health-200.png
```

Only include screenshots that have actually been captured.


---

## Monitoring Stack — Prometheus, Grafana and Loki

The project includes a monitoring and logging stack deployed as Nomad jobs. It monitors the Nomad/Consul environment, the host through Node Exporter, and the HubSpot application. Grafana provides dashboards for metrics and application logs.

### Monitoring architecture

```text
                         ┌─────────────────────────┐
                         │       Grafana           │
                         │  Metrics & Logs UI      │
                         └────────────┬────────────┘
                                      │
                         ┌────────────┴────────────┐
                         │                         │
                  ┌──────▼──────┐           ┌──────▼──────┐
                  │ Prometheus  │           │    Loki     │
                  │  Metrics    │           │ Application │
                  │  scraping   │           │    logs     │
                  └──────┬──────┘           └──────▲──────┘
                         │                         │
          ┌──────────────┼──────────────┐          │
          │              │              │          │
     ┌────▼────┐   ┌─────▼────┐   ┌─────▼──────┐   │
     │ Nomad   │   │ Consul   │   │ Node       │   │
     │ metrics │   │ metrics  │   │ Exporter   │   │
     └─────────┘   └──────────┘   └────────────┘   │
                                                    │
                                      ┌─────────────┴──────┐
                                      │ HubSpot application│
                                      │ Docker logs        │
                                      └────────────────────┘
```

### Monitoring components

| Component | Nomad job file | Endpoint | Purpose |
|---|---|---|---|
| Prometheus | `monitoring/prometheus.nomad.hcl` | `http://172.23.28.192:9090` | Scrapes and stores metrics |
| Grafana | `monitoring/grafana.nomad.hcl` | `http://172.23.28.192:3000` | Metrics and log dashboards |
| Loki | `monitoring/loki.nomad.hcl` | `http://172.23.28.192:3100` | Log aggregation |
| Node Exporter | `monitoring/node-exporter.nomad.hcl` | `http://172.23.28.192:9100` | Host-level metrics |
| HubSpot application | `nomad/hubspot-company.nomad.hcl` | `http://172.23.28.192:5104` | Application metrics and health |

> The IP address above is the address observed in the current WSL/Nomad environment. Treat it as an environment-specific value; verify the current allocation and service addresses after rescheduling or changing the environment.

### Prometheus scrape targets

Prometheus is configured to scrape the following targets:

| Target | Endpoint | Last verified status |
|---|---|---|
| Prometheus | `localhost:9090` | `UP` |
| Nomad | `172.23.28.192:4646` | `UP` |
| Consul | `172.23.28.192:8500` | `UP` |
| Node Exporter | `172.23.28.192:9100` | `UP` |
| HubSpot Company | `172.23.28.192:5104` | `UP` |

The HubSpot application exposes a `/metrics` endpoint with these custom metrics:

- `hubspot_http_requests_total` — HTTP request count, labelled by method and response status.
- `hubspot_http_request_duration_seconds_sum` — cumulative request duration.
- `hubspot_http_request_duration_seconds_count` — number of measured requests.

The metrics endpoint was verified to return `HTTP 200` and Prometheus' text exposition format. The Prometheus Targets API subsequently reported all five configured targets as `up`.

Verify current target health:

```bash
curl -s http://172.23.28.192:9090/api/v1/targets \
  | python3 -c "import sys,json; d=json.load(sys.stdin); [print(t['labels'].get('job'), t['labels'].get('instance'), t['health'], t.get('lastError','')) for t in d['data']['activeTargets']]"
```

Test application metrics directly:

```bash
curl -i http://172.23.28.192:5104/metrics
```

### Grafana dashboards

Grafana is configured with Prometheus and Loki data sources. The `Nomad Monitoring Dashboard` includes:

| Panel | Data source | Purpose |
|---|---|---|
| CPU Usage | Prometheus | Host CPU utilization |
| Memory Usage | Prometheus | Host memory utilization |
| Service Health | Prometheus | Scrape target availability |
| HubSpot Application Logs | Loki | Application log stream |
| Log Volume | Loki | Log volume over time |

PromQL used for CPU utilization:

```promql
100 * (1 - avg(rate(node_cpu_seconds_total{mode="idle"}[5m])) by (instance))
```

PromQL used for memory utilization:

```promql
100 * (1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes))
```

Prometheus service health query:

```promql
up
```

LogQL used for HubSpot application logs:

```logql
{job="hubspot-company"}
```

Log volume query:

```logql
sum(count_over_time({job="hubspot-company"}[1m]))
```

Dashboard screenshot:

![Nomad Monitoring Dashboard](screenshots/nomad-monitoring-dashboard.png)

### Application log forwarding to Loki

The repository includes `monitoring/ship_hubspot_logs.py`, which follows the HubSpot application container logs and pushes log entries to Loki's HTTP push API.

Run it from the repository root in WSL Ubuntu:

```bash
python3 monitoring/ship_hubspot_logs.py
```

Keep this process running while continuous log forwarding is required. This collector is manually started; it is not currently configured as a supervised Nomad service or an automatically restarted system service. If the process exits, new application logs will no longer be forwarded until it is started again.

### Deploy and inspect monitoring jobs

Validate and submit each monitoring job from the repository root:

```bash
nomad job validate monitoring/prometheus.nomad.hcl
nomad job run monitoring/prometheus.nomad.hcl

nomad job validate monitoring/grafana.nomad.hcl
nomad job run monitoring/grafana.nomad.hcl

nomad job validate monitoring/loki.nomad.hcl
nomad job run monitoring/loki.nomad.hcl

nomad job validate monitoring/node-exporter.nomad.hcl
nomad job run monitoring/node-exporter.nomad.hcl
```

Inspect job status:

```bash
nomad job status prometheus
nomad job status grafana
nomad job status loki
nomad job status node-exporter
```

### Monitoring verification summary

The following were verified in the development environment:

- Prometheus, Grafana, Loki and Node Exporter were deployed as Nomad jobs.
- Grafana Prometheus and Loki data sources were configured.
- The monitoring dashboard was saved with CPU, memory, service health and log panels.
- The HubSpot `/metrics` endpoint returned `HTTP 200`.
- Prometheus reported all five configured scrape targets as `up`.
- HubSpot application logs were successfully forwarded to Loki using the provided Python collector.

### Operational considerations

- The custom application metrics are stored in process memory. They reset when the application process/container restarts.
- The staging Gunicorn configuration uses one worker so the in-memory counters are exposed by the single application process. If the worker count is increased, use a multiprocess-aware metrics implementation or a shared metrics backend.
- The Loki log forwarding script must remain running for continuous log collection. Automatic restart/supervision is not configured yet.
- The monitoring endpoints and IP addresses documented above are specific to the current local WSL environment.

## Operational Notes

- Keep the self-hosted runner online while a GitHub Actions job is running.
- Keep the Nomad and Consul agents running during deployment and verification.
- Never commit Docker Hub tokens, HubSpot credentials, database passwords, or other secrets.
- The application endpoint was verified from WSL using the current allocation address. Windows `localhost:5104` was not confirmed as reachable in this setup.
- Retrieve the current allocation address after a reschedule or redeployment; do not rely on a previous allocation IP.
- Validate and commit changes to the Nomad job specification so the repository configuration remains aligned with the deployed configuration.
- The current GitHub Actions workflow uses the `staging-v2` image tag and commit-SHA tag, validates the Nomad job, then submits the job with `-force`. Confirm the latest workflow run in GitHub Actions after pushing changes.
- The current application metrics are lightweight in-memory counters; they are intended for this single-worker staging setup, not durable long-term metric storage.

---
