#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
readonly SCRIPT_DIR
BASE_CONFIG="${SCRIPT_DIR}/jail.local"
readonly BASE_CONFIG
SERVICES_PROFILE="/etc/fail2ban/jail.d/60-fail2ban-baseline-services.local"
readonly SERVICES_PROFILE
BASE_DEST="/etc/fail2ban/jail.d/10-fail2ban-baseline.conf"
readonly BASE_DEST

DRY_RUN=0
SERVICES_CSV=""
SERVICES_OPTION_SET=0
BACKUP_SUFFIX="$(date -u +%Y%m%dT%H%M%SZ).$$"
BASE_BACKUP=""
PROFILE_BACKUP=""
BASE_EXISTED=0
PROFILE_EXISTED=0

usage() {
  cat <<'USAGE'
Usage: sudo ./scripts/install.sh [options]

Detect the OS family, install Fail2Ban with its native package manager, deploy
this repository's SSH baseline, validate the merged configuration, and start
Fail2Ban. Optional service jails are installed only when explicitly selected.

Options:
  --enable-services LIST  Comma-separated jails to enable:
                          postfix,postfix-sasl,dovecot,nginx-http-auth,
                          nginx-botsearch,apache-auth,cyrus-imap
  --dry-run               Show detected platform and planned actions only
  -h, --help              Show this help

Examples:
  sudo ./scripts/install.sh
  sudo ./scripts/install.sh --enable-services postfix-sasl,dovecot
  ./scripts/install.sh --dry-run
USAGE
}

fail() {
  printf 'ERROR: %s\n' "$*" >&2
  exit 1
}

info() {
  printf '%s\n' "$*"
}

run() {
  printf '+'
  printf ' %q' "$@"
  printf '\n'
  if (( DRY_RUN == 0 )); then
    "$@"
  fi
}

while (($#)); do
  case "$1" in
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    --enable-services)
      (($# >= 2)) || fail "--enable-services requires a comma-separated jail list"
      SERVICES_CSV="$2"
      SERVICES_OPTION_SET=1
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      fail "Unknown option: $1"
      ;;
  esac
done

if (( SERVICES_OPTION_SET )) && [[ -z "$SERVICES_CSV" ]]; then
  fail "--enable-services requires at least one jail name"
fi

[[ -r /etc/os-release ]] || fail "Cannot identify this OS: /etc/os-release is missing"
# shellcheck disable=SC1091
. /etc/os-release
OS_ID="${ID,,}"
OS_LIKE="${ID_LIKE:-}"
OS_LIKE="${OS_LIKE,,}"
OS_NAME="${PRETTY_NAME:-$ID}"

PACKAGE_MANAGER=""
case " ${OS_ID} ${OS_LIKE} " in
  *" debian "*|*" ubuntu "*)
    PACKAGE_MANAGER="apt-get"
    ;;
  *" rhel "*|*" rocky "*|*" almalinux "*|*" centos "*|*" ol "*)
    PACKAGE_MANAGER="dnf"
    ;;
  *)
    fail "Unsupported OS family: ${OS_NAME}. Supported families: Debian/Ubuntu and RHEL-compatible systems."
    ;;
esac

if (( DRY_RUN == 0 )); then
  (( EUID == 0 )) || fail "Run as root, for example: sudo ./scripts/install.sh"
  [[ -d /run/systemd/system ]] || fail "This installer requires a running systemd host"
fi

[[ -f "$BASE_CONFIG" ]] || fail "Baseline config not found: $BASE_CONFIG"

ALLOWED_SERVICES=(
  postfix
  postfix-sasl
  dovecot
  nginx-http-auth
  nginx-botsearch
  apache-auth
  cyrus-imap
)
declare -A SELECTED_SERVICES=()
if [[ -n "$SERVICES_CSV" ]]; then
  IFS=',' read -r -a requested_services <<< "$SERVICES_CSV"
  for service in "${requested_services[@]}"; do
    [[ -n "$service" ]] || fail "The service list contains an empty entry"
    allowed=0
    for candidate in "${ALLOWED_SERVICES[@]}"; do
      if [[ "$service" == "$candidate" ]]; then
        allowed=1
        break
      fi
    done
    (( allowed == 1 )) || fail "Unsupported jail '$service'. Allowed: ${ALLOWED_SERVICES[*]}"
    SELECTED_SERVICES["$service"]=1
  done
fi

info "Detected OS: ${OS_NAME}"
info "Package manager: ${PACKAGE_MANAGER}"
if (( ${#SELECTED_SERVICES[@]} )); then
  selected_list=()
  for service in "${ALLOWED_SERVICES[@]}"; do
    if [[ -n "${SELECTED_SERVICES[$service]:-}" ]]; then
      selected_list+=("$service")
    fi
  done
  info "Optional jails requested: ${selected_list[*]}"
else
  info "No optional jails requested by this invocation."
  info "Any existing service override is preserved."
fi

if [[ "$PACKAGE_MANAGER" == "apt-get" ]]; then
  run apt-get update
  run apt-get install -y fail2ban
else
  run dnf install -y fail2ban
fi

if (( DRY_RUN )); then
  info "Would back up the installer-managed drop-in ${BASE_DEST} if present."
  info "Would install ${BASE_CONFIG} as ${BASE_DEST}; existing jail.local remains untouched."
  if (( ${#SELECTED_SERVICES[@]} )); then
    info "Would write selected optional jails to ${SERVICES_PROFILE}."
    info "The OS package's jail defaults determine service log paths and backends."
  fi
  info "Would validate with 'fail2ban-client --test', enable Fail2Ban, and restart it."
  exit 0
fi

restore_file() {
  local destination="$1"
  local backup_path="$2"
  local previously_existed="$3"
  if (( previously_existed )); then
    cp -a -- "$backup_path" "$destination"
  else
    rm -f -- "$destination"
  fi
}

restore_managed_config() {
  info "Restoring the previous installer-managed configuration."
  restore_file "$BASE_DEST" "$BASE_BACKUP" "$BASE_EXISTED"
  if (( ${#SELECTED_SERVICES[@]} )); then
    restore_file "$SERVICES_PROFILE" "$PROFILE_BACKUP" "$PROFILE_EXISTED"
  fi
}

restart_restored_config() {
  if ! systemctl restart fail2ban || ! wait_for_fail2ban; then
    info "Fail2Ban did not become ready with the restored configuration; inspect the service journal."
  fi
}

report_startup_failure() {
  local details
  details="$(systemctl status fail2ban --no-pager --full 2>&1 || true)
$(journalctl -u fail2ban --no-pager -n 40 2>&1 || true)"
  printf '%s\n' "$details" >&2
  if [[ "${GITHUB_ACTIONS:-}" == "true" ]]; then
    details="${details//'%'/'%25'}"
    details="${details//$'\r'/'%0D'}"
    details="${details//$'\n'/'%0A'}"
    details="${details//':'/'%3A'}"
    details="${details//','/'%2C'}"
    printf '::error title=Fail2Ban startup diagnostics::%s\n' "$details"
  fi
}

wait_for_fail2ban() {
  local attempt
  for ((attempt = 1; attempt <= 30; attempt++)); do
    if fail2ban-client status >/dev/null 2>&1; then
      return 0
    fi
    sleep 1
  done
  return 1
}

if [[ -e "$BASE_DEST" ]]; then
  BASE_EXISTED=1
  BASE_BACKUP="${BASE_DEST}.backup.${BACKUP_SUFFIX}"
  cp -a -- "$BASE_DEST" "$BASE_BACKUP"
  info "Backed up existing baseline to ${BASE_BACKUP}"
fi

if (( ${#SELECTED_SERVICES[@]} )); then
  install -d -m 0755 /etc/fail2ban/jail.d
  if [[ -e "$SERVICES_PROFILE" ]]; then
    PROFILE_EXISTED=1
    PROFILE_BACKUP="${SERVICES_PROFILE}.backup.${BACKUP_SUFFIX}"
    cp -a -- "$SERVICES_PROFILE" "$PROFILE_BACKUP"
    info "Backed up existing service profile to ${PROFILE_BACKUP}"
  fi
fi

install -D -m 0644 "$BASE_CONFIG" "$BASE_DEST"

if (( ${#SELECTED_SERVICES[@]} )); then
  profile_tmp="$(mktemp /etc/fail2ban/jail.d/.fail2ban-baseline-services.XXXXXX)"
  {
    printf '# Managed by %s; rerun the installer with the desired jail list to update.\n' "$0"
    for service in "${ALLOWED_SERVICES[@]}"; do
      if [[ -n "${SELECTED_SERVICES[$service]:-}" ]]; then
        printf '\n[%s]\nenabled = true\n' "$service"
      fi
    done
  } > "$profile_tmp"
  chmod 0644 "$profile_tmp"
  mv -f -- "$profile_tmp" "$SERVICES_PROFILE"
fi

if ! fail2ban-client --test; then
  info "Configuration validation failed; restoring previous repository-managed overrides."
  restore_managed_config
  fail "Fail2Ban configuration is invalid. Review the error above and host-specific log paths."
fi

if ! systemctl enable fail2ban; then
  report_startup_failure
  restore_managed_config
  fail "Could not enable the Fail2Ban service"
fi
if ! systemctl restart fail2ban; then
  report_startup_failure
  restore_managed_config
  restart_restored_config
  fail "Could not start or restart Fail2Ban"
fi
if ! wait_for_fail2ban; then
  report_startup_failure
  restore_managed_config
  restart_restored_config
  fail "Fail2Ban did not become ready within 30 seconds"
fi
fail2ban-client status
info "Fail2Ban is installed and running. Review each enabled jail and its logs before relying on it."
