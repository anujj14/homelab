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
  'theme': 'dark',
  'flowchart': {
    'curve': 'basis',
    'nodeSpacing': 24,
    'rankSpacing': 32,
    'padding': 16,
    'subGraphTitleMargin': {'top': 8, 'bottom': 16}
  },
  'themeVariables': {
    'fontFamily': 'Google Sans, Inter, Roboto, -apple-system, BlinkMacSystemFont, Segoe UI, sans-serif',
    'fontSize': '14px',
    'lineColor': '#5f6368',
    'edgeLabelBackground': '#0d1117'
  }
}}%%
flowchart TB
    subgraph gh["GitHub · CI & Automation"]
        direction TB
        dev("<b>Developer</b><br/>git push / PR")
        ren("<b>Renovate</b><br/>weekly PRs · patch automerge")
        ci("<b>validate.yaml</b><br/>gitleaks · shellcheck · yamllint<br/>kubeconform · OPA conftest")
        gitmain[("<b>homelab · main</b><br/>GitOps source")]
        dev --> ci
        ren --> ci
        ci -->|"checks pass"| gitmain
    end

    subgraph cl["Client Access"]
        direction TB
        tn(["<b>Tailnet Devices</b>"])
        lan(["<b>LAN Devices</b>"])
    end

    subgraph k3s["k3s Cluster · Arch Linux"]
        direction TB
        argo("<b>Argo CD</b><br/>gitops-sync · self-managed<br/>sync waves 0 to 3")

        subgraph w0["Wave 0 · Operators"]
            cnpg("<b>CloudNativePG</b><br/>operator")
            sealed("<b>SealedSecrets</b><br/>controller")
            tsop("<b>Tailscale Operator</b><br/>Ingress + Auto TLS")
        end

        subgraph w1["Wave 1 · Data & Secrets"]
            pg[("<b>immich-pg</b><br/>PG 18.7 + VectorChord<br/>NetworkPolicy")]
            sec("<b>SealedSecrets (6)</b><br/>ConfigMaps · RBAC")
        end

        subgraph w2["Wave 2 · Workloads & Observability"]
            immich("<b>Immich</b><br/>Server + ML")
            sx("<b>SearXNG</b>")
            vw("<b>Vaultwarden</b><br/>SQLite · NetPol")
            ivk[("<b>Valkey</b><br/>Immich")]
            svk[("<b>Valkey</b><br/>SearXNG")]
            nav("<b>Navidrome</b><br/>SQLite")
            oc("<b>OpenCloud</b>")
            dash("<b>Homepage</b><br/>+ Glance")
            bridge("<b>AdGuard Bridge</b><br/>EndpointSlice")
            prom("<b>Prometheus</b>")
            graf("<b>Grafana</b>")
            am("<b>Alertmanager</b>")

            immich --> ivk
            sx --> svk
            vw ~~~ nav
            ivk ~~~ oc
            svk ~~~ dash
            nav ~~~ bridge
            oc ~~~ prom
            dash ~~~ graf
            bridge ~~~ am
        end

        subgraph w3["Wave 3 · Alert Rules"]
            rules("<b>PrometheusRule</b><br/>homelab-alerts")
        end
    end

    subgraph host["Host Layer · Arch Linux"]
        direction TB
        ag("<b>AdGuard Home</b><br/>Podman quadlet · :53 / :8081")
        subgraph bk["Nightly 03:00 Backup · systemd-inhibit"]
            direction LR
            timer("<b>systemd timer</b><br/>SQLite · Secrets<br/>hostPath data")
            restic[("<b>restic repo</b><br/>encrypted")]
            rclone("<b>rclone sync</b><br/>--backup-dir")
            timer --> restic --> rclone
        end
        ag ~~~ bk
    end

    subgraph notif["Alerting"]
        direction LR
        tg(["<b>Telegram</b>"])
        hc(["<b>Healthchecks</b>"])
    end

    subgraph off["Off-Site DR"]
        drive[("<b>Google Drive</b><br/>encrypted restic<br/>+ media archive")]
    end

    %% Flows
    gitmain -.->|"GitOps pull"| argo
    argo -->|"sync"| w0
    cnpg -->|"manages"| pg
    sealed -->|"decrypts"| sec
    tsop -->|"Ingress"| w2
    pg -->|"SQL + Vectors"| immich
    prom -.->|"evaluates"| rules

    tn -->|"HTTPS · *.ts.net"| tsop
    lan -->|"DNS · :53"| ag
    bridge -.->|"Host Bridge"| ag

    am --> tg
    rclone -->|"sync"| drive
    bk -.->|"OnFailure"| tg
    bk -.->|"optional"| hc

    %% Google Material 3 Dark tonal cards
    classDef ci     fill:#292136,stroke:#c58af9,stroke-width:1.5px,color:#f3e8fd,rx:12,ry:12
    classDef client fill:#1a2d33,stroke:#78d9ec,stroke-width:1.5px,color:#e4f7fb,rx:12,ry:12
    classDef core   fill:#1e2a3a,stroke:#8ab4f8,stroke-width:1.5px,color:#e8f0fe,rx:12,ry:12
    classDef data   fill:#302a1a,stroke:#fdd663,stroke-width:1.5px,color:#fef7e0,rx:12,ry:12
    classDef app    fill:#1c2d23,stroke:#81c995,stroke-width:1.5px,color:#e6f4ea,rx:12,ry:12
    classDef obs    fill:#332020,stroke:#f28b82,stroke-width:1.5px,color:#fce8e6,rx:12,ry:12
    classDef hostn  fill:#25282e,stroke:#9aa0a6,stroke-width:1.5px,color:#e8eaed,rx:12,ry:12
    classDef offbox fill:#321f2b,stroke:#ff8bcb,stroke-width:1.5px,color:#fde7f3,rx:12,ry:12

    class dev,ren,ci,gitmain ci
    class tn,lan client
    class argo,cnpg,sealed,tsop,sec core
    class pg,ivk,svk data
    class immich,sx,vw,nav,oc,dash app
    class prom,graf,am,rules obs
    class bridge,ag,timer,restic,rclone hostn
    class tg,hc,drive offbox

    %% Material 3 Dark elevated surface containers
    style gh    fill:#1b1f27,stroke:#c58af9,stroke-width:1.5px,color:#c58af9,rx:14,ry:14
    style cl    fill:#1b1f27,stroke:#78d9ec,stroke-width:1.5px,color:#78d9ec,rx:14,ry:14
    style k3s   fill:#1b1f27,stroke:#8ab4f8,stroke-width:1.5px,color:#8ab4f8,rx:16,ry:16
    style w0    fill:#222730,stroke:#8ab4f8,stroke-width:1px,stroke-dasharray:5 4,color:#8ab4f8,rx:12,ry:12
    style w1    fill:#222730,stroke:#fdd663,stroke-width:1px,stroke-dasharray:5 4,color:#fdd663,rx:12,ry:12
    style w2    fill:#222730,stroke:#81c995,stroke-width:1px,stroke-dasharray:5 4,color:#81c995,rx:12,ry:12
    style w3    fill:#222730,stroke:#f28b82,stroke-width:1px,stroke-dasharray:5 4,color:#f28b82,rx:12,ry:12
    style host  fill:#1b1f27,stroke:#9aa0a6,stroke-width:1.5px,color:#e8eaed,rx:14,ry:14
    style bk    fill:#222730,stroke:#9aa0a6,stroke-width:1px,stroke-dasharray:5 4,color:#bdc1c6,rx:12,ry:12
    style notif fill:#1b1f27,stroke:#ff8bcb,stroke-width:1.5px,color:#ff8bcb,rx:14,ry:14
    style off   fill:#1b1f27,stroke:#ff8bcb,stroke-width:1.5px,color:#ff8bcb,rx:14,ry:14
```

One Lenovo Yoga laptop running Arch Linux is the whole datacenter. k3s runs the workloads, Argo CD pulls this repo recursively (`cluster/infrastructure/` and `cluster/apps/`) and reconciles drift, and every Ingress goes through the Tailscale Kubernetes Operator — answering at `https://<app>.<tailnet>.ts.net` with automatic TLS, tailnet-only, zero ports forwarded to the internet.

AdGuard Home deliberately runs on the host as a Podman quadlet rather than inside k3s so LAN DNS survives cluster downtime. At 03:00 every night, a systemd user timer (with `loginctl enable-linger`) dumps Vaultwarden and Navidrome SQLite databases (verified with `PRAGMA integrity_check`), exports and content-checks the SealedSecrets master key and cluster secrets, snapshots everything alongside the Immich library, Vaultwarden extras (`rsa_key.pem`, attachments, sends), and OpenCloud config into an encrypted `restic` repo, and mirrors non-secret media/data directories to Google Drive with `rclone` (`--backup-dir` prevents local deletions from wiping remote copies).

## 📦 What's running
<img width="1920" height="1200" alt="Screenshot from 2026-12-21 17-16-47" src="https://github.com/user-attachments/assets/62e85362-4958-4b1b-931a-8f73d083ae9c" />

- **Immich** — photos, with ML smart search on Postgres 18.7 + VectorChord (pinned chart + app tag)
- **Vaultwarden** — passwords (pinned tag, isolated via `NetworkPolicy`)
- **Navidrome** — music (pinned tag)
- **OpenCloud** — file sync (pinned tag; internal HTTP behind tailnet-only Ingress via `OC_INSECURE: "true"`)
- **SearXNG** + Valkey — meta search (`searxng` runs `:latest` on purpose — rolling daily builds, stateless)
- **Homepage** & **Glance** — dashboards (run `:latest` on purpose — stateless, break loudly, nothing to lose)
- **kube-prometheus-stack** — Prometheus, Grafana, and Telegram Alertmanager tuned for laptop RAM (512Mi Prometheus limit, 2-day retention) with custom alerts in `observability-rules.yaml`
- **AdGuard Home** — DNS for the LAN on the host as a Podman quadlet under systemd (pinned tag)

Underneath all of it: **Argo CD**, **Tailscale Operator**, **CloudNativePG**, and **SealedSecrets** (`cluster/infrastructure/`).

Everything is reachable on the tailnet at `https://<app>.<tailnet>.ts.net` — `immich.`, `vaultwarden.`, `navidrome.`, `opencloud.`, `searxng.`, `homepage.`, `glance.`, `argocd.`, `grafana.`, `adguard.`.

## 🔩 How it's put together

- **Argo CD App-of-Apps with recursive directory sync.** One root Application (`gitops-sync`) watches `cluster/` on `main` (`recurse: true`), split into `infrastructure/` and `apps/`. A second Application manages Argo CD's own Helm release. `dex`, `notifications`, and `applicationSet` are disabled.
- **Sync waves 0 → 1 → 2 → 3.** Wave 0 installs namespaces and operators (CloudNativePG, SealedSecrets, Tailscale Operator); wave 1 creates `immich-pg`, `SealedSecret` objects, and ConfigMaps; wave 2 deploys apps and monitoring; wave 3 applies `PrometheusRule` alerts.
- **ServerSideApply on CNPG and `kube-prometheus-stack`.** Their CRDs exceed client-side apply's 256KiB `last-applied-configuration` annotation limit.
- **Postgres as an operator, not a chart sidecar.** `immich-pg` is a CNPG Cluster on pinned PG18.7 with VectorChord loaded via the `extensions` stanza and `enablePodMonitor: true`. Extensions are pre-created at init so the runtime `immich` role runs **without `SUPERUSER`**. A `NetworkPolicy` restricts port `5432` strictly to `immich-server` pods while allowing `cnpg-system` (`8000`) and `monitoring` (`9187`).
- **All application secrets are SealedSecrets in Git.** Every app secret — `searxng-secret`, `vaultwarden-admin`, `opencloud-secrets`, `homepage-secrets`, `grafana-admin-credentials`, and `alertmanager-telegram` — is encrypted with `kubeseal` and committed inline. Bootstrap/runtime infrastructure secrets (`operator-oauth` created manually during bootstrap and `argocd-secret` generated by Argo CD) stay out of Git and are captured nightly inside encrypted `restic`.
- **Storage pragmatic for a single node.** `immich-library` uses a static `hostPath` PV with `persistentVolumeReclaimPolicy: Retain` so chart bumps or prunes cannot delete photos. Lightweight stateful apps (`Vaultwarden`, `Navidrome`, `OpenCloud`) use direct `hostPath` mounts; `immich-pg` uses k3s `local-path` (24h Postgres RPO via Immich's daily dump).
- **Hardening enforced by Policy-as-Code.** Across every raw `Deployment`, `StatefulSet`, `DaemonSet`, and `Job` (including `initContainers`), CI (`conftest` → `policy/policy.rego`) mechanically enforces `runAsNonRoot: true`, `seccompProfile: RuntimeDefault`, no `privileged: true`, `allowPrivilegeEscalation: false`, `capabilities.drop: [ALL]`, no extra `capabilities.add`, CPU/memory requests + memory limit, `readinessProbe`/`livenessProbe` on app containers, and explicit image tags (with `:latest` restricted to the allowlist). The single documented exception is `searxng` (root entrypoint + `CHOWN`/`SETGID`/`SETUID` to drop privileges internally). Chart-deployed containers rely on chart defaults.
- **Encrypted, verified nightly backups.** The 03:00 timer runs under `systemd-inhibit` with `flock` locking, dumps Vaultwarden and Navidrome SQLite via `.timeout 10000` + `.backup` + `PRAGMA integrity_check`, exports the SealedSecrets master key (`grep tls.key` gated) + Argo CD & Tailscale secrets, checks Immich's 02:00 DB dump freshness (`gunzip -t`), snapshots everything (including Vaultwarden `rsa_key.pem`/attachments/sends and OpenCloud `config/`) into encrypted `restic` (`7d / 4w / 6m` + Sunday `restic check`), and mirrors non-secret folders (`navidrome` music, `opencloud/data`, etc.) to Google Drive with `--backup-dir`. Failures trigger `OnFailure` → Telegram (`~/.config/homelab/notify.env`) and an optional `HEALTHCHECK_URL` dead-man's switch (`~/.config/homelab/backup.env`, wired via an `ERR` trap). Neither Vaultwarden, OpenCloud config, nor `~/.config/restic/password` (`chmod 600`) is uploaded plaintext to Google Drive.
- **CI + Renovate.** GitHub Actions runs `gitleaks` (full history), `shellcheck`, `yamllint`, pinned `kubeconform`, and `conftest` (`policy/policy.rego`) on every push to `main` and PR. Renovate runs weekly across Helm charts, Kubernetes images, Immich's nested app tag, CNPG Postgres (pinned to major 18), VectorChord, the AdGuard quadlet, annotated CI tool pins (`gitleaks`, `kubeconform`, `conftest`), and the README Argo CD bootstrap chart version.

## 🚀 Bootstrap from bare metal
<details>
<summary><b>The steps</b></summary>

From a blank Arch install to a synced cluster. Assumes my paths and tailnet domain (`/home/anuj`, `snapper-larch.ts.net`); adjust for yours. *(Unverified end-to-end until a full VM restore drill is completed.)*

0. **Prerequisites & repo checkout** — host tools, rootless DNS port 53, and `rclone` remote:

   ```bash
   sudo pacman -S --needed git kubectl helm kubeseal sqlite restic rclone podman rsync curl bind
   # Rootless Podman needs unprivileged access to port 53 for AdGuard DNS:
   echo 'net.ipv4.ip_unprivileged_port_start=53' | sudo tee /etc/sysctl.d/99-rootless-dns.conf
   sudo sysctl --system

   git clone https://github.com/anujj14/homelab && cd homelab
   # Configure the `gdrive` remote (run `rclone authorize "drive"` on a browser machine if headless)
   rclone config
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

3. **Host services, linger & local secrets** — AdGuard quadlet and nightly backup units:

   ```bash
   sudo loginctl enable-linger "$USER"   # user timers & quadlets run headless without login
   mkdir -p ~/.config/containers/systemd ~/.config/systemd/user ~/.config/restic ~/.config/homelab ~/.local/bin
   # Place your offline restic passphrase at ~/.config/restic/password (never stored in Google Drive)
   chmod 600 ~/.config/restic/password
   # Optional: create ~/.config/homelab/notify.env (TELEGRAM_BOT_TOKEN, TELEGRAM_CHAT_ID)
   # and ~/.config/homelab/backup.env (HEALTHCHECK_URL=https://hc-ping.com/<uuid>), both chmod 600
   cp system/adguard.container ~/.config/containers/systemd/
   cp system/homelab-backup.{service,timer} system/homelab-backup-notify-failure.service ~/.config/systemd/user/
   cp system/ultimate-backup.sh ~/.local/bin/ && chmod 700 ~/.local/bin/ultimate-backup.sh
   systemctl --user daemon-reload
   systemctl --user start adguard.service   # Quadlet-generated units are started, not enabled
   systemctl --user enable --now homelab-backup.timer
   ```

4. **Restore data from Drive + restic — BEFORE Argo CD deploys apps** (so volumes and keys are on disk before pods start):

   ```bash
   # Pull encrypted restic repo + non-secret app data from Google Drive
   rclone copy gdrive:Homelab/immich-encrypted-backup /home/anuj/immich-encrypted-backup --transfers 8
   rclone copy gdrive:Homelab/navidrome /home/anuj/navidrome --transfers 8
   rclone copy gdrive:Homelab/opencloud /home/anuj/opencloud --transfers 8
   rclone copy gdrive:Homelab/adguard /home/anuj/adguard --transfers 8

   # Restore the large Immich library directly into place (avoids exhausting Arch's /tmp tmpfs)
   sudo restic -r /home/anuj/immich-encrypted-backup \
     --password-file /home/anuj/.config/restic/password \
     restore latest --target / --include /home/anuj/immich-app/library
   sudo chown -R 3000:3000 /home/anuj/immich-app/library

   # Restore small secrets, DB dumps, Vaultwarden extras, and OpenCloud config to disk (not /tmp)
   mkdir -p ~/restore
   restic -r /home/anuj/immich-encrypted-backup \
     --password-file /home/anuj/.config/restic/password \
     restore latest --target ~/restore \
     --include /home/anuj/kubernetes-backups \
     --include /home/anuj/vaultwarden \
     --include /home/anuj/opencloud

   # Pre-seed Vaultwarden, Navidrome, and OpenCloud state before workloads boot
   cp ~/restore/home/anuj/kubernetes-backups/vaultwarden.sqlite3 /home/anuj/vaultwarden/data/db.sqlite3
   rsync -a ~/restore/home/anuj/vaultwarden/data/ /home/anuj/vaultwarden/data/
   cp ~/restore/home/anuj/kubernetes-backups/navidrome.db /home/anuj/navidrome/data/navidrome.db
   rsync -a ~/restore/home/anuj/opencloud/config/ /home/anuj/opencloud/config/
   ```

5. **Tailscale Operator OAuth credentials** — required before wave 0 brings up `tailscale-operator`:

   ```bash
   kubectl create namespace tailscale
   kubectl -n tailscale create secret generic operator-oauth \
     --from-literal=client_id='<tailscale-oauth-client-id>' \
     --from-literal=client_secret='<tailscale-oauth-client-secret>'
   ```

6. **Argo CD bootstrap & secret restore** — install the pinned chart once, restore `argocd-secret` (preserves Homepage/Glance API tokens), then hand ownership to Git:

   ```bash
   helm repo add argo https://argoproj.github.io/argo-helm
   helm install argocd argo/argo-cd --version 10.20.12 -n argocd --create-namespace
   # Strip cluster-generated metadata from the backed-up argocd-secret before applying
   grep -vE '^ *(uid|resourceVersion|creationTimestamp):' ~/restore/home/anuj/kubernetes-backups/argocd-secret.yaml \
     | kubectl apply --dry-run=server -f -
   grep -vE '^ *(uid|resourceVersion|creationTimestamp):' ~/restore/home/anuj/kubernetes-backups/argocd-secret.yaml \
     | kubectl apply -f -
   kubectl -n argocd rollout restart deploy/argocd-server
   kubectl apply -f cluster/infrastructure/argocd.yaml
   ```

7. **Wait for wave 0 & restore the SealedSecrets master key**:

   ```bash
   until kubectl -n kube-system get deploy/sealed-secrets-controller &>/dev/null; do sleep 5; done
   kubectl -n kube-system rollout status deploy/sealed-secrets-controller --timeout=300s
   kubectl apply -f ~/restore/home/anuj/kubernetes-backups/sealed-secrets-key.yaml
   kubectl -n kube-system rollout restart deploy/sealed-secrets-controller
   ```

   Wait for all waves (operators → `immich-pg` + secrets → apps → alert rules) to converge:

   ```bash
   kubectl get apps -n argocd -w
   kubectl -n immich get clusters.postgresql.cnpg.io immich-pg -w
   ```

8. **Restore the Immich Postgres database** — pause auto-sync, scale Immich down, and replace the fresh empty DB with Immich's 02:00 gzipped SQL dump *(inspect `gunzip -c "$LATEST_DUMP" | head -50` first; if the dump includes `CREATE DATABASE`/`\connect` lines from `pg_dumpall`, adapt per Immich's official restore docs)*:

   ```bash
   LATEST_DUMP=$(ls -t /home/anuj/immich-app/library/backups/immich-db-backup-*.sql.gz | head -n 1)

   # 0. Pause Argo CD selfHeal and scale Immich down before touching Postgres
   kubectl -n argocd patch app gitops-sync --type merge -p '{"spec":{"syncPolicy":{"automated":null}}}'
   kubectl -n argocd patch app immich      --type merge -p '{"spec":{"syncPolicy":{"automated":null}}}'
   kubectl -n immich scale deploy --all --replicas=0

   # SAFETY: refuse to proceed if immich-server is still running
   if kubectl -n immich get pods -l app.kubernetes.io/name=server --no-headers 2>/dev/null | grep -q Running; then
     echo "ERROR: immich-server is still Running. Aborting destructive DB restore." >&2
     exit 1
   fi

   # 1. Drop & recreate empty DB (REBUILD-ONLY!)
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

   # 3. Restore over TCP with app password + Immich's search_path rewrite + stop-on-error
   PGPW=$(kubectl -n immich get secret immich-pg-app -o jsonpath='{.data.password}' | base64 -d)
   gunzip --stdout "$LATEST_DUMP" \
     | sed "s/SELECT pg_catalog.set_config('search_path', '', false);/SELECT pg_catalog.set_config('search_path', 'public, pg_catalog', true);/g" \
     | kubectl -n immich exec -i immich-pg-1 -- env PGPASSWORD="$PGPW" \
         psql -h 127.0.0.1 -U immich -d immich --single-transaction -v ON_ERROR_STOP=1

   # 4. Re-enable GitOps auto-sync (scales Immich back up cleanly) and remove staging dir
   kubectl apply -f cluster/infrastructure/argocd.yaml
   rm -rf ~/restore
   ```

9. **Verify** *(run the `curl` loop from any tailnet-connected device)*:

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
gitleaks detect --source . --verbose --redact
shellcheck system/*.sh
yamllint -c .yamllint.yaml cluster/
kubeconform -strict -summary -ignore-missing-schemas \
  -schema-location default \
  -schema-location '[https://raw.githubusercontent.com/datreeio/CRDs-catalog/main/](https://raw.githubusercontent.com/datreeio/CRDs-catalog/main/){{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json' \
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
│   ├── infrastructure/                     # wave 0–3 platform, DB & monitoring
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
- Moving an Ingress between namespaces makes the Tailscale operator provision `<name>-1.<tailnet>.ts.net`. Delete the stale operator Service in the old namespace in the same change.
- Argo CD green ≠ working app. Sync health is not workload health — check pods.
- A rollback without `git revert` doesn't stick — `selfHeal: true` converges the cluster back to Git.

## 🚧 Still building

- [x] Failed-backup alerting via systemd `OnFailure` → Telegram; in-cluster alerts via Alertmanager → Telegram
- [ ] Replace the manual bare-metal bootstrap & DR runbook with an idempotent Ansible playbook (host packages, `sysctl`, Podman quadlet, systemd timers, k3s, `restic`/`rclone` restore, and Argo CD handoff in a single run, with offline creds via `ansible-vault`)
- [ ] Weekly automated restore verification (`homelab-verify.sh` timer) + bare-metal restore drill for measured RTO/RPO
- [ ] Replace `opencloud.yaml` `hostAliases` with CoreDNS forwarding (`*.snapper-larch.ts.net` → `100.100.100.100`)
- [ ] Dedicated hardware someday — for now, a laptop is doing the job

## 🫡 Acknowledgements

- [**k3s**](https://k3s.io) · [**Argo CD**](https://argoproj.github.io/argo-cd) · [**Tailscale**](https://tailscale.com) · [**CloudNativePG**](https://cloudnative-pg.io) + [**VectorChord**](https://github.com/tensorchord/VectorChord) · [**Bitnami SealedSecrets**](https://github.com/bitnami-labs/sealed-secrets) · [**restic**](https://restic.net) + [**rclone**](https://rclone.org)
- And Immich, Vaultwarden, Navidrome, OpenCloud, SearXNG, Homepage, Glance, AdGuard Home — the actual point of the cluster.

<div align="center">

<sub>Built for me. Take what's useful.</sub>

</div>

