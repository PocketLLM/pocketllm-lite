#!/usr/bin/env bash
# Blorple Local Shell Bridge — One-Line Setup & Deep-Link Pairing
# Safe usage (downloads to file first; never pipe curl straight to sh):
#   curl -fsSL https://www.blorple.app/setup.sh -o ~/blorple-setup.sh && bash ~/blorple-setup.sh
#
# Supports:
#   - Termux (Android non-root ARM64 / ARM / x86_64)
#   - Android Built-In Linux Terminal (AVF / Debian VM)
#   - Standard Linux hosts (local / SSH forwarded)

set -euo pipefail

BRIDGE_VERSION="1.0.65"
PRIMARY_BASE="https://www.blorple.app/bridge"
RELEASE_BASE="https://github.com/blorpleapp/blorple/releases/download/v${BRIDGE_VERSION}"
INSTALL_DIR="${HOME}/.local/bin"
WORKSPACE_DIR="${HOME}/blorple_workspace"
CONFIG_DIR="${HOME}/.config/blorple-bridge"
TOKEN_FILE="${CONFIG_DIR}/token"
LOG_FILE="${CONFIG_DIR}/bridge.log"
PID_FILE="${CONFIG_DIR}/bridge.pid"
PORT="${BLORPLE_BRIDGE_PORT:-8765}"

printf '\n=== Blorple Local Shell Bridge Setup (v%s) ===\n\n' "${BRIDGE_VERSION}"

# 1. Detect runtime environment (Termux vs Android AVF Debian VM vs Linux)
BACKEND="linux"
DEVICE_NAME="$(hostname 2>/dev/null || echo 'Linux')"

if [ -n "${TERMUX_VERSION:-}" ] || [[ "${PREFIX:-}" == *"com.termux"* ]]; then
  BACKEND="termux"
  DEVICE_NAME="Termux · This phone"

  # Detect deprecated/experimental Google Play Store Termux build
  if [ "${TERMUX_APK_RELEASE:-}" = "GOOGLE_PLAY_STORE" ] || [ -f "${PREFIX:-}/etc/termux-play-store" ]; then
    printf '\033[1;33mWARNING: Google Play Store build of Termux detected.\033[0m\n'
    printf 'The Play Store build is deprecated and has broken package repositories.\n'
    printf 'Please install Termux from F-Droid or GitHub Releases:\n'
    printf '  https://www.blorple.app/code\n\n'
  fi
elif [ -f /etc/debian_version ] && { [ -d /dev/virtio-ports ] || [[ "${USER:-}" == *"droid"* ]]; }; then
  BACKEND="avf_linux"
  DEVICE_NAME="Android Linux (AVF)"
fi

printf '[1/6] Environment detected: %s (%s)\n' "${BACKEND}" "$(uname -m)"

# 2. Non-interactive prerequisite packages (keep existing configs automatically)
printf '[2/6] Checking prerequisites non-interactively...\n'
export DEBIAN_FRONTEND=noninteractive

if [ "${BACKEND}" = "termux" ]; then
  if ! command -v curl >/dev/null 2>&1 || ! command -v sha256sum >/dev/null 2>&1; then
    pkg update -y -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" || true
    pkg install -y -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" curl coreutils openssl-tool || true
  fi
elif command -v apt-get >/dev/null 2>&1; then
  if ! command -v curl >/dev/null 2>&1 || ! command -v sha256sum >/dev/null 2>&1; then
    if [ "$(id -u)" -eq 0 ]; then
      apt-get update -qq && apt-get install -y -qq -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" curl ca-certificates coreutils
    elif command -v sudo >/dev/null 2>&1; then
      sudo DEBIAN_FRONTEND=noninteractive apt-get update -qq && sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" curl ca-certificates coreutils
    fi
  fi
fi

# 3. Map architecture and install SHA-256 verified blorple-bridge binary
RAW_ARCH="$(uname -m)"
case "${RAW_ARCH}" in
  aarch64|arm64) ARCH="arm64" ;;
  armv7l|armv8l|armhf|arm) ARCH="arm" ;;
  x86_64|amd64) ARCH="amd64" ;;
  *)
    printf 'Unsupported CPU architecture: %s\n' "${RAW_ARCH}" >&2
    exit 1
    ;;
esac

mkdir -p "${INSTALL_DIR}" "${WORKSPACE_DIR}" "${CONFIG_DIR}"
chmod 700 "${CONFIG_DIR}"

BIN_NAME="blorple-bridge-linux-${ARCH}"
BIN_PATH="${INSTALL_DIR}/blorple-bridge"
TMP_BIN="${CONFIG_DIR}/${BIN_NAME}.tmp"
TMP_SUMS="${CONFIG_DIR}/SHA256SUMS.bridge"

download_and_verify() {
  local base_url="$1"
  rm -f "${TMP_BIN}" "${TMP_SUMS}"
  if ! curl -fsSL "${base_url}/${BIN_NAME}" -o "${TMP_BIN}"; then
    return 1
  fi
  if ! curl -fsSL "${base_url}/SHA256SUMS.bridge" -o "${TMP_SUMS}"; then
    rm -f "${TMP_BIN}"
    return 1
  fi
  local expected_sha actual_sha
  expected_sha="$(grep -E "[[:space:]]${BIN_NAME}\$" "${TMP_SUMS}" | awk '{print $1}' | head -n1 | tr -d '\r')"
  actual_sha="$(sha256sum "${TMP_BIN}" | awk '{print $1}')"
  if [ -z "${expected_sha}" ] || [ "${expected_sha}" != "${actual_sha}" ]; then
    rm -f "${TMP_BIN}" "${TMP_SUMS}"
    printf 'ERROR: SHA-256 verification failed from %s!\n  expected: %s\n  actual:   %s\n' "${base_url}" "${expected_sha}" "${actual_sha}" >&2
    return 2
  fi
  mv "${TMP_BIN}" "${BIN_PATH}"
  chmod 755 "${BIN_PATH}"
  rm -f "${TMP_SUMS}"
  printf '      SHA-256 verified: %s\n' "${actual_sha}"
  return 0
}

printf '[3/6] Installing blorple-bridge (%s)...\n' "${BIN_NAME}"
if download_and_verify "${PRIMARY_BASE}"; then
  :
elif download_and_verify "${RELEASE_BASE}"; then
  :
elif [ -x "${BIN_PATH}" ]; then
  printf '      Using existing local binary at %s\n' "${BIN_PATH}"
else
  printf 'ERROR: Could not download %s from blorple.app or GitHub Releases.\n' "${BIN_NAME}" >&2
  printf 'Check internet access or see https://www.blorple.app/code for manual build steps.\n' >&2
  exit 1
fi

# 4. Generate cryptographically random 256-bit Bearer token (reused if already present)
printf '[4/6] Preparing 256-bit Bearer authentication token...\n'
if [ -s "${TOKEN_FILE}" ]; then
  TOKEN="$(tr -d '[:space:]' < "${TOKEN_FILE}")"
else
  if command -v openssl >/dev/null 2>&1; then
    TOKEN="blrp_$(openssl rand -hex 32)"
  else
    TOKEN="blrp_$(head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n')"
  fi
  umask 077
  printf '%s\n' "${TOKEN}" > "${TOKEN_FILE}"
fi

# 5. Acquire Termux wake-lock and start bridge strictly on 127.0.0.1
printf '[5/6] Starting blorple-bridge on 127.0.0.1:%s...\n' "${PORT}"
if [ "${BACKEND}" = "termux" ] && command -v termux-wake-lock >/dev/null 2>&1; then
  termux-wake-lock || true
  printf '      termux-wake-lock acquired\n'
fi

if [ -f "${PID_FILE}" ]; then
  OLD_PID="$(cat "${PID_FILE}" 2>/dev/null || true)"
  if [ -n "${OLD_PID}" ] && kill -0 "${OLD_PID}" 2>/dev/null; then
    kill "${OLD_PID}" 2>/dev/null || true
    sleep 0.5
  fi
fi

nohup "${BIN_PATH}" \
  --port "${PORT}" \
  --token "${TOKEN}" \
  --workspace "${WORKSPACE_DIR}" \
  --backend "${BACKEND}" \
  > "${LOG_FILE}" 2>&1 &
BRIDGE_PID=$!
printf '%s\n' "${BRIDGE_PID}" > "${PID_FILE}"

sleep 0.8
if ! kill -0 "${BRIDGE_PID}" 2>/dev/null; then
  printf 'ERROR: Bridge exited unexpectedly. Log:\n' >&2
  cat "${LOG_FILE}" >&2
  exit 1
fi

if curl -fsS -H "Authorization: Bearer ${TOKEN}" "http://127.0.0.1:${PORT}/v1/health" >/dev/null 2>&1; then
  printf '      Bridge healthy on http://127.0.0.1:%s (PID %s)\n' "${PORT}" "${BRIDGE_PID}"
else
  printf 'WARNING: Bridge started (PID %s) but health probe did not reply yet.\n' "${BRIDGE_PID}"
fi

# 6. Hand focus back to Blorple via custom deep link (with manual fallback)
ENCODED_NAME="$(printf '%s' "${DEVICE_NAME}" | sed 's/ /%20/g; s/·/%C2%B7/g')"
PAIR_URI="blorple://pair?host=127.0.0.1&port=${PORT}&token=${TOKEN}&backend=${BACKEND}&name=${ENCODED_NAME}"

printf '\n[6/6] Pairing with Blorple...\n'
if [ "${BACKEND}" = "termux" ] && command -v termux-open-url >/dev/null 2>&1; then
  termux-open-url "${PAIR_URI}" || true
  printf '      Opened Blorple automatically!\n'
else
  printf '      Automatic URL handoff unavailable in this environment.\n'
fi

printf '\n--- Manual Pairing Details (if Blorple did not open) ---\n'
printf '  Host:  127.0.0.1\n'
printf '  Port:  %s\n' "${PORT}"
printf '  Token: %s\n' "${TOKEN}"
printf '  URI:   %s\n' "${PAIR_URI}"
printf '\nTip (Android 12+): Set Termux Battery to Unrestricted so Android does not sleep the bridge.\n\n'
