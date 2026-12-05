<div align="center">

# 🛰️ anuj's homelab

**A single-node k3s cluster on Arch Linux. Declarative, GitOps-driven, reachable only from the tailnet.**

**k3s · Argo CD · Tailscale · CloudNativePG · SealedSecrets · restic**

[![Validate Kubernetes Manifests](https://github.com/anujj14/homelab/actions/workflows/validate.yaml/badge.svg)](https://github.com/anujj14/homelab/actions/workflows/validate.yaml)
[![k3s](https://img.shields.io/badge/k3s-single--node-326ce5?style=flat-square&logo=kubernetes&logoColor=white)](https://k3s.io)
[![Argo CD](https://img.shields.io/badge/argo--cd-app--of--apps-18376a?style=flat-square&logo=argo&logoColor=white)](https://argoproj.github.io/argo-cd)
[![Tailscale](https://img.shields.io/badge/tailscale-operator-1a1a1a?style=flat-square&logo=tailscale&logoColor=white)](https://tailscale.com)
[![CloudNativePG](https://img.shields.io/badge/cloudnative--pg-postgres--operator-336791?style=flat-square&logo=postgresql&logoColor=white)](https://cloudnative-pg.io)
[![SealedSecrets](https://img.shields.io/badge/sealed--secrets-secrets--in--git-6c2bd9?style=flat-square)](https://github.com/bitnami-labs/sealed-secrets)

</div>

---

> The repo is the cluster. Everything Argo CD needs to build it — namespaces, charts, the Postgres cluster, sealed secrets, ingresses, alert rules — lives here, and a nightly timer carries encrypted snapshots off the box.

---

## 🧭 Overview

```mermaid
%%{init: {
  'theme': 'base',
  'flowchart': { 'curve': 'basis', 'nodeSpacing': 50, 'rankSpacing': 70, 'padding': 24, 'htmlLabels': true },
  'themeVariables': {
    'fontSize': '22px',
    'fontFamily': 'JetBrains Mono, Fira Code, ui-monospace, SFMono-Regular, Menlo, Consolas, monospace',
    'background': '#151515',
    'primaryColor': '#202020',
    'primaryTextColor': '#e8e8d3',
    'primaryBorderColor': '#605958',
    'lineColor': '#888888',
    'edgeLabelBackground': '#151515',
    'clusterBkg': '#1c1c1c',
    'clusterBorder': '#3a3a3a'
  }
}}%%
flowchart TB
    client(["<b>💻 Tailnet Devices</b><br/><i>laptop · phone · mac</i>"]):::external
    git[("<b>🐙 anujj14/homelab</b><br/><i>GitOps source · main</i>")]:::external
    drive[("<b>☁️ Google Drive</b><br/><i>off-site encrypted backups</i>")]:::external

    subgraph host["🖥️ Host — Arch Linux (Lenovo Yoga)"]
        direction LR
        adguard["<b>🛡️ AdGuard Home</b><br/><i>Podman quadlet · :53 / :8081</i>"]:::hostNode
        timer["<b>⏱️ Nightly Backup · 03:00</b><br/><i>systemd-inhibit · restic + rclone</i>"]:::hostNode
    end

    subgraph k3s["☸️ k3s — Single-Node Cluster"]
        direction TB
        argocd["<b>🔄 Argo CD</b><br/><i>App-of-Apps · gitops-sync</i>"]:::core

        subgraph w0["🧱 Wave 0 · Infrastructure"]
            direction LR
            tsop["<b>🔐 Tailscale Operator</b><br/><i>Ingress + Auto TLS</i>"]:::core
            cnpg["<b>🐘 CloudNativePG</b><br/><i>Postgres Operator</i>"]:::core
            sealed["<b>🔑 SealedSecrets</b><br/><i>Controller</i>"]:::core
        end

        subgraph w1["💾 Wave 1 · Data & Secrets"]
            direction LR
            pg[("<b>🗄️ immich-pg</b><br/><i>PG18.7 + VectorChord</i>")]:::data
            ss["<b>🔒 SealedSecrets</b><br/><i>+ ConfigMaps</i>"]:::data
        end

        subgraph w2["🚀 Wave 2 · Workloads & Monitoring"]
            direction TB
            subgraph w2a[" "]
                direction LR
                immich["<b>📸 Immich</b>"]:::app
                vault["<b>🔐 Vaultwarden</b>"]:::app
                nav["<b>🎵 Navidrome</b>"]:::app
                oc["<b>☁️ OpenCloud</b>"]:::app
            end
            subgraph w2b[" "]
                direction LR
                sx["<b>🔍 SearXNG</b>"]:::app
                dash["<b>📊 Homepage · Glance</b>"]:::app
                obs["<b>📈 Prometheus · Grafana</b><br/><i>+ Telegram Alertmanager</i>"]:::app
                bridge["<b>🌉 AdGuard Bridge</b><br/><i>10.42.0.1:8081</i>"]:::hostNode
            end
        end
    end

    client -->|"HTTPS · *.snapper-larch.ts.net"| tsop
    git -.->|"GitOps pull"| argocd
    argocd -->|"wave 0"| w0
    argocd -->|"wave 1"| w1
    argocd -->|"wave 2"| w2
    tsop --> w2
    bridge --> adguard
    pg -->|"SQL + Vectors"| immich
    timer -->|"encrypted restic + archive"| drive

    %% ── Jellybeans: flat dark nodes, muted outlines ──
    classDef external fill:#202020,stroke:#8197bf,stroke-width:1.5px,color:#e8e8d3,rx:10,ry:10
    classDef hostNode fill:#202020,stroke:#ffb964,stroke-width:1.5px,color:#e8e8d3,rx:10,ry:10
    classDef core     fill:#202020,stroke:#605958,stroke-width:1.5px,color:#e8e8d3,rx:10,ry:10
    classDef data     fill:#202020,stroke:#605958,stroke-width:1.5px,color:#e8e8d3,rx:10,ry:10
    classDef app      fill:#202020,stroke:#605958,stroke-width:1.5px,color:#e8e8d3,rx:10,ry:10

    %% ── containers: neutral panels, color only in the titles ──
    style host fill:#1c1c1c,stroke:#ffb964,stroke-width:1.5px,stroke-dasharray:6 4,color:#ffb964,rx:14,ry:14
    style k3s  fill:#181818,stroke:#8197bf,stroke-width:1.5px,color:#8197bf,rx:16,ry:16
    style w0   fill:#1c1c1c,stroke:#3a3a3a,stroke-width:1px,stroke-dasharray:4 4,color:#c6b6ee,rx:12,ry:12
    style w1   fill:#1c1c1c,stroke:#3a3a3a,stroke-width:1px,stroke-dasharray:4 4,color:#8fbfdc,rx:12,ry:12
    style w2   fill:#1c1c1c,stroke:#3a3a3a,stroke-width:1px,stroke-dasharray:4 4,color:#99ad6a,rx:12,ry:12
    style w2a  fill:none,stroke:none
    style w2b  fill:none,stroke:none

    %% ── edges: quiet grey, GitOps pull dashed in blue ──
    linkStyle default stroke:#888888,stroke-width:1.5px
    linkStyle 1 stroke:#8197bf,stroke-width:1.5px,stroke-dasharray:6 5
```

One Lenovo Yoga laptop running Arch Linux is the whole datacenter. k3s runs the workloads, Argo CD pulls this repo recursively (`cluster/infrastructure/` and `cluster/apps/`) and reconciles drift, and every Ingress goes through the Tailscale Kubernetes Operator — answering at `https://<app>.snapper-larch.ts.net` with automatic TLS, tailnet-only, zero ports forwarded to the internet.

AdGuard Home deliberately runs on the host as a Podman quadlet rather than inside k3s so LAN DNS survives cluster downtime. At 03:00 every night, a systemd user timer (with `loginctl enable-linger`) dumps Vaultwarden and Navidrome SQLite databases, exports and content-checks the SealedSecrets master key and cluster secrets, snapshots everything alongside the Immich library into an encrypted `restic` repo, and mirrors a whitelist to Google Drive with `rclone` (`--backup-dir` prevents local deletions from wiping remote copies).

## 📦 What's running

- **Immich** — photos, with ML smart search on Postgres 18.7 + VectorChord (pinned chart + app tag)
- **Vaultwarden** — passwords (pinned tag, isolated via `NetworkPolicy`)
- **Navidrome** — music (pinned tag)
- **OpenCloud** — file sync (pinned tag; internal HTTP behind tailnet-only Ingress via `OC_INSECURE: "true"`)
- **SearXNG** + Valkey — meta search (`searxng` runs `:latest` on purpose — rolling daily builds, stateless)
- **Homepage** & **Glance** — dashboards (run `:latest` on purpose — stateless, break loudly, nothing to lose)
- **kube-prometheus-stack** — Prometheus, Grafana, and Telegram Alertmanager tuned for laptop RAM (512Mi Prometheus limit, 2-day retention) with custom alerts in `observability-rules.yaml`
- **AdGuard Home** — DNS for the LAN on the host as a Podman quadlet under systemd (pinned tag)

Underneath all of it: **Argo CD**, **Tailscale Operator**, **CloudNativePG**, and **SealedSecrets** (`cluster/infrastructure/`).

Everything is reachable on the tailnet at `https://<app>.snapper-larch.ts.net` — `immich.`, `vaultwarden.`, `navidrome.`, `opencloud.`, `searxng.`, `homepage.`, `glance.`, `argocd.`, `grafana.`, `adguard.`.

## 🔩 How it's put together

- **Argo CD App-of-Apps with recursive directory sync.** One root Application (`gitops-sync`) watches `cluster/` on `main` (`recurse: true`), split into `infrastructure/` and `apps/`. A second Application manages Argo CD's own Helm release. `dex`, `notifications`, and `applicationSet` are disabled.
- **Sync waves 0 → 1 → 2.** Wave 0 installs namespaces and operators (CloudNativePG, SealedSecrets, Tailscale Operator); wave 1 creates `immich-pg`, `SealedSecret` objects, and ConfigMaps; wave 2 deploys apps, monitoring, and alert rules.
- **ServerSideApply on CNPG and `kube-prometheus-stack`.** Their CRDs exceed client-side apply's 256KiB `last-applied-configuration` annotation limit.
- **Postgres as an operator, not a chart sidecar.** `immich-pg` is a CNPG Cluster on pinned PG18.7 with VectorChord loaded via the `extensions` stanza and `enablePodMonitor: true`. Extensions are pre-created at init so the runtime `immich` role runs **without `SUPERUSER`**. A `NetworkPolicy` restricts port `5432` strictly to `immich-server` pods while allowing `cnpg-system` (`8000`) and `monitoring` (`9187`).
- **100% SealedSecrets in Git.** Every app secret — `searxng-secret`, `vaultwarden-admin`, `opencloud-secrets`, `homepage-secrets`, `grafana-admin-credentials`, and `alertmanager-telegram` — is encrypted with `kubeseal` and committed inline.
- **Storage pragmatic for a single node.** `immich-library` uses a static `hostPath` PV with `persistentVolumeReclaimPolicy: Retain` so chart bumps or prunes cannot delete photos. Lightweight stateful apps (`Vaultwarden`, `Navidrome`, `OpenCloud`) use direct `hostPath` mounts; `immich-pg` uses k3s `local-path` (24h Postgres RPO via Immich's daily dump).
- **Hardening enforced by Policy-as-Code.** Every raw-manifest Deployment defines requests/limits, probes, `seccompProfile: RuntimeDefault`, `allowPrivilegeEscalation: false`, `capabilities.drop: [ALL]`, and `runAsNonRoot: true` — enforced mechanically in CI by `conftest` (`policy/policy.rego`). The single documented root exception is `searxng` (upstream entrypoint starts as root to fix permissions and drops to `searxng`, restricted to `CHOWN`/`SETGID`/`SETUID`). Chart-deployed containers rely on chart defaults.
- **Encrypted, verified nightly backups.** The 03:00 timer runs under `systemd-inhibit` with `flock` locking, dumps Vaultwarden and Navidrome SQLite via `.backup` + `PRAGMA integrity_check`, exports the SealedSecrets master key (`grep tls.key` gated) + Argo CD & Tailscale secrets, checks Immich's 02:00 DB dump freshness (`gunzip -t`), snapshots into encrypted `restic` with `7d / 4w / 6m` retention + Sunday `restic check`, and mirrors non-secret folders to Google Drive with `--backup-dir`. Neither Vaultwarden nor the `restic` password (`~/.config/restic/password`, `chmod 600`) is uploaded plaintext to Google Drive.
- **CI + Renovate.** GitHub Actions runs `gitleaks` (full history), `shellcheck`, `yamllint`, pinned `kubeconform`, and `conftest` (`policy/policy.rego`) on every push to `main` and PR. Renovate runs weekly across Helm charts, Kubernetes images, Immich's nested app tag, CNPG Postgres, VectorChord, the AdGuard quadlet, and pinned CI tools (`gitleaks`, `kubeconform`, `conftest`).

## 🚀 Bootstrap from bare metal
<details>
<summary><b>The steps</b></summary>

From a blank Arch install to a synced cluster. Assumes my paths and tailnet domain (`/home/anuj`, `snapper-larch.ts.net`); adjust for yours.

0. **Prerequisites** — host tools required by bootstrap, backups, and AdGuard:

   ```bash
   sudo pacman -S --needed kubectl helm kubeseal sqlite restic rclone podman rsync curl
   # Rootless Podman needs unprivileged access to port 53 for AdGuard DNS:
   echo 'net.ipv4.ip_unprivileged_port_start=53' | sudo tee /etc/sysctl.d/99-rootless-dns.conf
   sudo sysctl --system
   ```

1. **Host directories** — every `hostPath` in `cluster/` and `system/`:

   ```bash
   mkdir -p /home/anuj/{immich-app/library,vaultwarden/data,navidrome/data,navidrome/music,opencloud/config,opencloud/data,adguard/work,adguard/conf,immich-encrypted-backup,documents,kubernetes-backups,backups}
   # Immich containers run as uid 3000; the library must belong to them
   sudo chown -R 3000:3000 /home/anuj/immich-app/library
   ```

2. **k3s** — default install (every Ingress uses `ingressClassName: tailscale`):

   ```bash
   curl -sfL https://get.k3s.io | sh -s - server
   sudo systemctl enable --now k3s
   mkdir -p ~/.kube && sudo cp /etc/rancher/k3s/k3s.yaml ~/.kube/config && sudo chown "$(id -u):$(id -g)" ~/.kube/config
   ```

3. **Host services, linger & restic password** — AdGuard quadlet and nightly backup units:

   ```bash
   sudo loginctl enable-linger "$USER"   # user timers & quadlets run headless without login
   mkdir -p ~/.config/containers/systemd ~/.config/systemd/user ~/.config/restic ~/.local/bin
   # Place your offline restic passphrase at ~/.config/restic/password (never stored in Google Drive)
   chmod 600 ~/.config/restic/password
   cp system/adguard.container ~/.config/containers/systemd/
   cp system/homelab-backup.{service,timer} system/homelab-backup-notify-failure.service ~/.config/systemd/user/
   cp system/ultimate-backup.sh ~/.local/bin/ && chmod 700 ~/.local/bin/ultimate-backup.sh
   systemctl --user daemon-reload
   systemctl --user enable --now adguard.service homelab-backup.timer
   ```

4. **Tailscale Operator OAuth credentials** — required before wave 0 brings up `tailscale-operator`:

   ```bash
   kubectl create namespace tailscale
   kubectl -n tailscale create secret generic operator-oauth \
     --from-literal=client_id='<tailscale-oauth-client-id>' \
     --from-literal=client_secret='<tailscale-oauth-client-secret>'
   ```

5. **Argo CD bootstrap** — install the pinned chart once by hand, then hand ownership to Git:

   ```bash
   helm repo add argo https://argoproj.github.io/argo-helm
   helm install argocd argo/argo-cd --version 10.9.6 -n argocd --create-namespace
   kubectl apply -f cluster/infrastructure/argocd.yaml
   ```

6. **Restore data from Drive + restic — BEFORE apps deploy** (so the SealedSecrets master key and app data exist on disk):

   ```bash
   # Pull encrypted restic repo + non-secret app data from Google Drive
   rclone copy gdrive:Homelab/immich-encrypted-backup /home/anuj/immich-encrypted-backup --transfers 8
   rclone copy gdrive:Homelab/navidrome /home/anuj/navidrome --transfers 8
   rclone copy gdrive:Homelab/opencloud /home/anuj/opencloud --transfers 8
   rclone copy gdrive:Homelab/adguard /home/anuj/adguard --transfers 8

   # Decrypt latest restic snapshot (Immich library + Vaultwarden/Navidrome DB dumps + cluster secrets)
   restic -r /home/anuj/immich-encrypted-backup \
     --password-file /home/anuj/.config/restic/password \
     restore latest --target /tmp/restore

   # Pre-seed app volumes so pods see their state on first boot
   rsync -a /tmp/restore/home/anuj/immich-app/library/ /home/anuj/immich-app/library/
   sudo chown -R 3000:3000 /home/anuj/immich-app/library
   cp /tmp/restore/home/anuj/kubernetes-backups/vaultwarden.sqlite3 /home/anuj/vaultwarden/data/db.sqlite3
   cp /tmp/restore/home/anuj/kubernetes-backups/navidrome.db /home/anuj/navidrome/data/navidrome.db
   ```

7. **Let wave 0 land & restore the SealedSecrets master key** — before wave 1/2 apps need their decrypted secrets:

   ```bash
   kubectl -n kube-system rollout status deploy/sealed-secrets-controller --timeout=300s
   kubectl apply -f /tmp/restore/home/anuj/kubernetes-backups/sealed-secrets-key.yaml
   kubectl -n kube-system rollout restart deploy/sealed-secrets-controller
   ```

   Wait for all waves (operators → `immich-pg` + secrets → apps) to converge:

   ```bash
   kubectl get apps -n argocd -w
   kubectl -n immich get clusters.postgresql.cnpg.io immich-pg -w
   ```

8. **Restore the Immich Postgres database** — replace the fresh empty DB created on first boot with Immich's 02:00 gzipped SQL dump:

   ```bash
   LATEST_DUMP=$(ls -t /home/anuj/immich-app/library/backups/immich-db-backup-*.sql.gz | head -n 1)

   # 1. Drop & recreate empty DB (only run on a rebuild!)
   kubectl -n immich exec -i immich-pg-1 -- psql -U postgres -d postgres <<'SQL'
   SELECT pg_terminate_backend(pid) FROM pg_stat_activity
    WHERE datname = 'immich' AND pid <> pg_backend_pid();
   DROP DATABASE immich;
   CREATE DATABASE immich OWNER immich;
   SQL

   # 2. Pre-create extensions as superuser (immich role is non-superuser)
   kubectl -n immich exec -i immich-pg-1 -- psql -U postgres -d immich <<'SQL'
   CREATE EXTENSION IF NOT EXISTS vchord CASCADE;
   CREATE EXTENSION IF NOT EXISTS vector CASCADE;
   CREATE EXTENSION IF NOT EXISTS earthdistance CASCADE;
   SQL

   # 3. Restore with Immich's official search_path rewrite + stop-on-error
   gunzip --stdout "$LATEST_DUMP" \
     | sed "s/SELECT pg_catalog.set_config('search_path', '', false);/SELECT pg_catalog.set_config('search_path', 'public, pg_catalog', true);/g" \
     | kubectl -n immich exec -i immich-pg-1 -- \
         psql -U immich -d immich --single-transaction -v ON_ERROR_STOP=1

   # 4. Restart Immich pods to reconnect cleanly
   kubectl -n immich rollout restart deploy/immich-server deploy/immich-machine-learning
   ```

9. **Verify**:

   ```bash
   kubectl get apps -n argocd
   kubectl get pods -A | grep -vE 'Running|Completed'
   for h in immich vaultwarden navidrome opencloud searxng homepage glance argocd adguard grafana; do
     curl -s -o /dev/null -w "$h %{http_code}\n" "https://${h}.snapper-larch.ts.net"
   done
   dig @127.0.0.1 example.com +short
   systemctl --user list-timers | grep homelab
   ```
</details>

## 🔧 Working on it

Pre-push validation (matches CI):

```bash
shellcheck system/*.sh
yamllint -c .yamllint.yaml cluster/
kubeconform -strict -summary -ignore-missing-schemas \
  -schema-location default \
  -schema-location 'https://raw.githubusercontent.com/datreeio/CRDs-catalog/main/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json' \
  cluster/
conftest test cluster/ --policy policy/
```

Sealing a secret (controller is `sealed-secrets-controller` in `kube-system`):

```bash
kubectl -n homepage create secret generic homepage-secrets \
    --from-literal=immich-key='...' \
    --dry-run=client -o yaml \
  | kubeseal --controller-namespace kube-system -o yaml >> cluster/apps/homepage.yaml

# Single raw value:
printf '%s' 'value' | kubeseal --raw --namespace searxng --name searxng-secret \
  --controller-namespace kube-system --from-file=/dev/stdin
```

Toggling monitoring off/on — moving the files **is** the switch:

```bash
mkdir -p paused && git mv cluster/infrastructure/observability.yaml cluster/infrastructure/observability-rules.yaml paused/
```


## 🔍 When something's off

```bash
kubectl get apps -n argocd                  # app sync & health
kubectl get pods -A | grep -vE 'Running|Completed'
kubectl -n <namespace> logs <pod> --previous
kubectl -n <namespace> describe pod <pod>
sudo crictl ps -a                           # containerd layer
sudo journalctl -u k3s -f                   # node logs
journalctl --user -u homelab-backup.service # nightly backup logs

```

## 📁 Repo layout

```plaintext
.
├── cluster/                                # Argo CD gitops-sync root (recurse: true)
│   ├── infrastructure/                     # wave 0–2 platform, DB & monitoring
│   │   ├── argocd.yaml                     # Argo CD self-management + gitops-sync root app
│   │   ├── cloudnative.yaml                # CNPG operator + immich-pg Cluster + NetworkPolicy
│   │   ├── sealed-secrets.yaml             # Bitnami SealedSecrets controller (kube-system)
│   │   ├── tailscale-operator.yaml         # Tailscale Ingress + TLS operator
│   │   ├── observability.yaml              # kube-prometheus-stack + Grafana + Telegram Alertmanager
│   │   └── observability-rules.yaml        # PrometheusRule alert definitions
│   └── apps/                               # wave 2 user workloads
│       ├── immich.yaml                     # Immich + static PV/PVC (Retain) + Ingress
│       ├── vaultwarden.yaml                # Vaultwarden + SealedSecret + NetworkPolicy
│       ├── navidrome.yaml
│       ├── opencloud.yaml
│       ├── searxng.yaml                    # SearXNG + Valkey + SealedSecret
│       ├── homepage.yaml / glance.yaml     # Dashboards (shared namespace & SealedSecret)
│       └── adguard-proxy.yaml              # EndpointSlice bridge to host AdGuard (:8081)
├── policy/
│   └── policy.rego                         # OPA/conftest policy-as-code enforced in CI
├── system/                                 # Host-level units & scripts (outside Argo CD)
│   ├── adguard.container                   # Podman quadlet — AdGuard Home (:53 DNS, :8081 admin)
│   ├── homelab-backup.service / .timer     # 03:00 oneshot under systemd-inhibit
│   ├── homelab-backup-notify-failure.service
│   └── ultimate-backup.sh                  # sqlite + secrets → restic (encrypted) → rclone
├── .github/workflows/validate.yaml         # gitleaks + shellcheck + yamllint + kubeconform + conftest
├── .yamllint.yaml
├── .gitignore
├── renovate.json                           # Weekly PRs (charts, images, CNPG, VectorChord, quadlets, CI tools)
└── LICENSE                                 # Apache 2.0
```

## ⚠️ Small print

- `prune: true` is real — `git rm` a manifest and the workload is gone. `git rm` `immich-pg` and you've deleted the database.
- CNPG `bootstrap:` changes only apply to **newly created** clusters — editing them in Git does nothing to a running `immich-pg`.
- The Postgres `NetworkPolicy` admits port `5432` by label `app.kubernetes.io/name: server`. Verify DB connectivity after Immich chart upgrades.
- The `immich` Postgres role is intentionally non-superuser; if a future Immich upgrade introduces a brand-new extension, pre-create it as `postgres` before upgrading.
- The Immich library must be owned by `3000:3000`, or the server pod crashes on boot.
- The `restic` password (`~/.config/restic/password`) is the one secret NOT in any backup — keep an offline copy (password manager / printed) or every snapshot is unreadable.
- `SealedSecret` objects bind to name + namespace. Move an app to a new namespace, re-seal its secrets in the same PR.
- Moving an Ingress between namespaces makes the Tailscale operator provision `<name>-1.snapper-larch.ts.net`. Delete the stale operator Service in the old namespace in the same change.
- Argo CD green ≠ working app. Sync health is not workload health — check pods.
- A rollback without `git revert` doesn't stick — `selfHeal: true` converges the cluster back to Git.

## 🚧 Still building

- [x] Alerting on degraded pods, low disk/RAM, and failed nightly backups (Alertmanager → Telegram + systemd `OnFailure`)
- [ ] Weekly automated restore verification (`homelab-verify.sh` timer) + bare-metal restore drill for measured RTO/RPO
- [ ] Replace `opencloud.yaml` `hostAliases` with CoreDNS forwarding (`*.snapper-larch.ts.net` → `100.100.100.100`)
- [ ] Dedicated hardware someday — for now, a laptop is doing the job

## 🫡 Acknowledgements

- [**k3s**](https://k3s.io) · [**Argo CD**](https://argoproj.github.io/argo-cd) · [**Tailscale**](https://tailscale.com) · [**CloudNativePG**](https://cloudnative-pg.io) + [**VectorChord**](https://github.com/tensorchord/VectorChord) · [**Bitnami SealedSecrets**](https://github.com/bitnami-labs/sealed-secrets) · [**restic**](https://restic.net) + [**rclone**](https://rclone.org)
- And Immich, Vaultwarden, Navidrome, OpenCloud, SearXNG, Homepage, Glance, AdGuard Home — the actual point of the cluster.

<div align="center">

<sub>Built for me. Take what's useful.</sub>

</div>

