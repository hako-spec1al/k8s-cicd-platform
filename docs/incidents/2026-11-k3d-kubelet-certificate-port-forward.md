# Incident Report: k3d Kubelet Certificate Mismatch Broke Port-Forwarding

- **Date recorded:** 2026-11-10
- **Environment:** GitHub Codespaces, k3d
- **Cluster:** `platform`
- **Status:** Resolved; exact recovery action not recorded.

## Symptoms

After the Codespace had not been used for about two weeks, port-forwarding to
Grafana (`3000`), Argo CD (`8082`), and Prometheus (`9090`) failed. The relevant
deployments and StatefulSet reported successful rollouts, but `kubectl
port-forward` returned a kubelet TLS verification error:

```text
tls: failed to verify certificate: x509: certificate is valid for
127.0.0.1, ::1, 172.18.0.3, not 172.18.0.2
```

Ports `81`, `6443`, and the API port `8000` remained accessible.

## Findings

At diagnosis time, both k3d nodes were `Ready` and the affected workloads were
`Running`. The server node had internal IP `172.18.0.2`; the agent node had
internal IP `172.18.0.3`. Grafana, Argo CD, and Prometheus were scheduled on the
server node, while the API pod was on the agent.

The API server could not verify the serving certificate presented by the
server-node kubelet: the certificate contained the agent IP, not the server IP
used for the connection. This explains why port-forwarding to pods on the server
failed while the API port-forward to a pod on the agent continued to work.

The evidence confirms a kubelet serving-certificate/IP mismatch. It does not
establish why the certificate and node IP diverged; a stale certificate after
the long pause or container restart is a possibility, not a confirmed cause.
The workloads themselves had rolled out successfully.

## Resolution

The user later confirmed that the affected ports were working again and that
the cluster data was retained. The exact recovery operation was not recorded,
so this report does not attribute recovery to certificate rotation or any
specific restart procedure. The cluster was not recreated.

## Data-preserving response

- Confirm the current context, node IPs, workload status, and pod placement
  before changing anything.
- Do not run `setup-codespaces.sh` for this symptom: it deletes and recreates
  the `platform` cluster.
- Do not delete the cluster, node containers, Docker volumes, or certificates
  as an initial troubleshooting step.
- If stopping the cluster is needed, use the data-preserving `k3d cluster stop`
  and `k3d cluster start` commands in the
  [operations runbook](../runbooks/operational-commands.md), then recheck node
  readiness and port-forwarding.
- If the TLS mismatch persists, preserve the diagnostic output and back up
  important data before attempting node or certificate maintenance. Do not
  manually remove certificate files; follow the K3s certificate procedure
  appropriate for the k3d containerized node.

## Follow-up

See the [port-forward TLS troubleshooting steps](../runbooks/operational-commands.md#port-forward-tls-errors)
in the operations runbook.
