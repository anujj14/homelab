#!/bin/bash
# ultimate-backup.sh v2 — nightly pipeline: dumps -> restic (encrypted) -> Google Drive
set -euo pipefail
umask 077

BACKUP_DIR="/home/anuj/kubernetes-backups"
RESTIC_REPO="/home/anuj/immich-encrypted-backup"
RESTIC_PASS_FILE="/home/anuj/.config/restic/password"
IMMICH_LIBRARY="/home/anuj/immich-app/library"
IMMICH_BACKUPS="${IMMICH_LIBRARY}/backups"
ARCHIVE_DIR="gdrive:Homelab-Archive/$(date +%F)"
# Optional dead-man's switch (set HEALTHCHECK_URL in ~/.config/homelab/backup.env)
HEALTHCHECK_URL="${HEALTHCHECK_URL:-}"

WARNINGS=0
warn() { echo "WARN: $*" >&2; WARNINGS=$((WARNINGS + 1)); }
ping_health() {
  if [[ -n "$HEALTHCHECK_URL" ]]; then
    curl -fsS --retry 3 "${HEALTHCHECK_URL}${1:-}" >/dev/null 2>&1 || true
  fi
}
trap 'ping_health "/fail"' ERR

# 0. Single-instance lock — timer run + manual run must never overlap
exec 9>"${XDG_RUNTIME_DIR:-/tmp}/homelab-backup.lock"
if ! flock -n 9; then
  echo "ERROR: another ultimate-backup.sh is already running." >&2
  ping_health "/fail"
  exit 1
fi

echo "=== Ultimate Homelab Backup Started: $(date) ==="

# 1. Network check (non-zero exit so systemd marks the run failed)
if ! ping -c 1 -W 5 8.8.8.8 &>/dev/null; then
  echo "ERROR: Network offline. Backup failed." >&2
  exit 1
fi

# 2. restic password file must exist outside any synced folder
if [[ ! -r "$RESTIC_PASS_FILE" ]]; then
  echo "ERROR: Restic password file missing at $RESTIC_PASS_FILE" >&2
  exit 1
fi

restic_cmd() { restic -r "$RESTIC_REPO" --password-file "$RESTIC_PASS_FILE" "$@"; }

mkdir -p "$BACKUP_DIR"

# 3a. Vaultwarden: clean SQLite dump + integrity gate
sqlite3 -cmd ".timeout 10000" /home/anuj/vaultwarden/data/db.sqlite3 ".backup '${BACKUP_DIR}/vaultwarden.sqlite3'"
if [[ ! -s "${BACKUP_DIR}/vaultwarden.sqlite3" ]]; then
  echo "ERROR: vaultwarden.sqlite3 dump is empty." >&2
  ping_health "/fail"
  exit 1
fi
if ! sqlite3 "${BACKUP_DIR}/vaultwarden.sqlite3" "PRAGMA integrity_check;" | grep -qx ok; then
  echo "ERROR: vaultwarden.sqlite3 failed PRAGMA integrity_check." >&2
  ping_health "/fail"
  exit 1
fi

# 3b. Navidrome: clean SQLite dump + integrity check (live navidrome.db is excluded from rclone)
if [[ -f /home/anuj/navidrome/data/navidrome.db ]]; then
  sqlite3 -cmd ".timeout 10000" /home/anuj/navidrome/data/navidrome.db ".backup '${BACKUP_DIR}/navidrome.db'"
  if [[ ! -s "${BACKUP_DIR}/navidrome.db" ]]; then
    warn "navidrome.db dump is empty"
  elif ! sqlite3 "${BACKUP_DIR}/navidrome.db" "PRAGMA integrity_check;" | grep -qx ok; then
    warn "navidrome.db failed PRAGMA integrity_check"
  fi
fi

# 3c. SealedSecrets master keys (label has NO hyphen in 'sealedsecrets')
kubectl get secret -n kube-system \
  -l sealedsecrets.bitnami.com/sealed-secrets-key \
  -o yaml > "${BACKUP_DIR}/sealed-secrets-key.yaml"

if ! grep -q 'tls.key' "${BACKUP_DIR}/sealed-secrets-key.yaml"; then
  echo "ERROR: sealed-secrets-key.yaml contains no tls.key — label matched zero Secrets. Aborting." >&2
  ping_health "/fail"
  exit 1
fi

# 3d. Other cluster secrets
kubectl get secret argocd-secret -n argocd -o yaml > "${BACKUP_DIR}/argocd-secret.yaml"
if ! grep -q 'kind: Secret' "${BACKUP_DIR}/argocd-secret.yaml"; then
  echo "ERROR: argocd-secret export is empty." >&2
  ping_health "/fail"
  exit 1
fi
kubectl get secret operator-oauth -n tailscale -o yaml > "${BACKUP_DIR}/tailscale-oauth.yaml" 2>/dev/null \
  || warn "tailscale/operator-oauth secret not found — Tailscale Ingress will need manual re-auth after DR"

# 3e. Immich DB dump freshness check (Immich dumps daily at 02:00 into library/backups)
LATEST_DUMP="$( { ls -1t "${IMMICH_BACKUPS}"/immich-db-backup-*.sql.gz 2>/dev/null || true; } | head -n 1 )"
if [[ -z "$LATEST_DUMP" ]]; then
  warn "no immich-db-backup-*.sql.gz under ${IMMICH_BACKUPS} — Postgres has NO current backup"
elif [[ -n "$(find "$LATEST_DUMP" -mmin +1800 2>/dev/null)" ]]; then
  warn "newest Immich DB dump is older than 30h: ${LATEST_DUMP}"
elif ! gunzip -t "$LATEST_DUMP" 2>/dev/null; then
  warn "newest Immich DB dump fails gunzip -t (corrupt): ${LATEST_DUMP}"
fi

# 4. Encrypted restic snapshot (Immich library + DB dumps + secrets + Vaultwarden extras + OpenCloud config)
BACKUP_PATHS=("$IMMICH_LIBRARY" "$BACKUP_DIR")
for p in \
  /home/anuj/vaultwarden/data/attachments \
  /home/anuj/vaultwarden/data/sends \
  /home/anuj/vaultwarden/data/rsa_key.pem \
  /home/anuj/opencloud/config; do
  [[ -e "$p" ]] && BACKUP_PATHS+=("$p")
done

echo "-> Running encrypted restic snapshot..."
restic_cmd backup "${BACKUP_PATHS[@]}"

echo "-> Pruning old restic snapshots..."
restic_cmd forget --keep-daily 7 --keep-weekly 4 --keep-monthly 6 --prune

# Weekly repository integrity check (Sundays)
if [[ "$(date +%u)" == "7" ]]; then
  echo "-> Weekly restic check (10% of data)..."
  restic_cmd check --read-data-subset=10%
fi

# 5. rclone whitelist — encrypted restic repo goes to Drive; NO plaintext secrets or live SQLite DBs
FILTER_FILE="$(mktemp)"
trap 'rm -f "$FILTER_FILE"' EXIT
cat << 'EOF' > "$FILTER_FILE"
- /navidrome/data/cache/**
- /navidrome/data/navidrome.db*
- /opencloud/config/**
- /documents/restic-password.txt
- /vaultwarden/**
- /movies/**
+ /adguard/**
+ /documents/**
+ /immich-encrypted-backup/**
+ /navidrome/**
+ /opencloud/**
+ /pictures/**
+ /backups/**
+ /downloads/**
- **
EOF

# 6. Sync whitelist to Google Drive with deletion safety net
echo "-> Syncing allowed folders to Google Drive..."
rclone sync /home/anuj gdrive:Homelab \
  --filter-from "$FILTER_FILE" \
  --backup-dir "$ARCHIVE_DIR" \
  --links \
  --fast-list \
  --bwlimit 8M \
  --verbose

# 7. Report + dead-man's-switch
if (( WARNINGS > 0 )); then
  echo "=== Backup COMPLETED WITH ${WARNINGS} WARNING(S): $(date) ===" >&2
  ping_health "/fail"
  exit 2
fi
echo "=== Ultimate Backup Completed Successfully: $(date) ==="
ping_health ""
