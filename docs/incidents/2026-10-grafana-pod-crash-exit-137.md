# Incident Report: Grafana Pod Crash (Exit Code 137) and Port-Forward Failure

- **Date recorded:** 2026-10-27
- **Environment:** GitHub Codespaces (4-core, 16GB RAM), k3d, kube-prometheus-stack
- **Status:** Resolved / Mitigated

## Symptoms

- `kubectl port-forward` to Grafana port 3000 terminated with exit code 1
  (`connection reset by peer`, `lost connection to pod`).
- The `monitoring-grafana` pod restarted repeatedly (16 restarts recorded) with
  `Exit Code: 137` (SIGKILL).
- Grafana logs reported upstream request timeouts (`status=499`,
  `context deadline exceeded`, `Handler timeout`) to the Prometheus datasource
  (`/api/ds/query`), with durations up to 40-50 seconds.

## Root Cause

- The low CPU limit (`limits.cpu: 200m`) caused severe throttling during active
  dashboard use with short auto-refresh intervals (5 seconds).
- Query saturation and request backpressure led to liveness probe timeouts or
  memory spikes, triggering Kubelet termination (SIGKILL / 137).

## Impact

Grafana restarted repeatedly and could not reliably serve dashboards or
port-forward connections. Prometheus datasource queries also experienced long
timeouts.

## Resolution

- Increased Grafana resource limits (CPU to 1000m, memory to 1024Mi) and adjusted
  Prometheus limits in the
  [`kube-prometheus-stack-values.yaml`](../../monitoring/kube-prometheus-stack-values.yaml)
  configuration.
- Relaxed Grafana liveness probe parameters
  (`timeoutSeconds: 15`, `failureThreshold: 10`).

## Follow-up

- Set dashboard refresh rates to at least 1 minute, or turn refresh off, during
  local development.
- Ensure CPU limits for UI and proxy components account for dashboard query
  bursts, not only baseline idle load.
- Tune probe timeouts to tolerate transient backend saturation without causing
  premature container restarts.