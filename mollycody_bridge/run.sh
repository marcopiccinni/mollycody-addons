#!/usr/bin/with-contenv bashio
# shellcheck shell=bash
set -e

DEVICE_ID="$(bashio::config 'device_id')"
CAMERA_NAME="$(bashio::config 'camera_name')"
SESSION_FILE="$(bashio::config 'session_file')"
SECRETS_FILE="$(bashio::config 'secrets_file')"
LOG_LEVEL="$(bashio::config 'log_level')"

# --- validation -----------------------------------------------------------
if [ -z "${DEVICE_ID}" ]; then
    bashio::exit.nok "device_id is empty. Set the feeder's Tuya devId in the add-on options."
fi
if ! bashio::fs.file_exists "${SESSION_FILE}"; then
    bashio::exit.nok "session file not found: ${SESSION_FILE} (put your session.json there)."
fi
if ! bashio::fs.file_exists "${SECRETS_FILE}"; then
    bashio::exit.nok "secrets file not found: ${SECRETS_FILE} (put your secrets.env there)."
fi

# --- secrets.env (MC_APP_KEY, MC_APP_SECRET, MC_CERT_SHA256, MC_BMP_KEY, MC_CHKEY) ---
set -a
# shellcheck disable=SC1090
. "${SECRETS_FILE}"
set +a
for v in MC_APP_KEY MC_APP_SECRET MC_CERT_SHA256 MC_BMP_KEY MC_CHKEY; do
    if [ -z "${!v:-}" ]; then
        bashio::exit.nok "secrets file is missing ${v}."
    fi
done

# --- session.json (sid/ecode/host/device_id written by the integration) ---
SID="$(jq -r '.sid // ""' "${SESSION_FILE}")"
ECODE="$(jq -r '.ecode // ""' "${SESSION_FILE}")"
PHONE_DEVICE_ID="$(jq -r '.device_id // ""' "${SESSION_FILE}")"
HOST="$(jq -r '.host // "https://a1.tuyaeu.com"' "${SESSION_FILE}")"
if [ -z "${SID}" ] || [ -z "${PHONE_DEVICE_ID}" ]; then
    bashio::exit.nok "session.json has no sid/device_id; re-run the integration login."
fi

# host -> bare hostname (the bridge normalizes anyway)
API_HOST="${HOST#https://}"; API_HOST="${API_HOST#http://}"; API_HOST="${API_HOST%%/*}"

# The Tuya Mobile SDK signing key is pkg_cert_bmp_secret (same scheme the
# integration and go2rtc fork use). The bridge fetches the device local key and
# P2P password from the cloud itself (tuya.m.device.get + rtc.config.get), so no
# other secret is needed here.
PKG="and.mollycody.app01"
SIGNING_KEY="${PKG}_${MC_CERT_SHA256}_${MC_BMP_KEY}_${MC_APP_SECRET}"

# Two-way talk (the camera speaker). On-demand: a WebRTC talk session opens only
# while an RTSP client (Home Assistant) pushes mic audio to the backchannel, so a
# viewer's stream and any playing sound are left alone until someone talks. The
# feeder answers PCMU/8000 on this path (verified), so no extra audio config.
TALK_ARGS=()
if bashio::config.true 'talkback'; then
    TALK_ARGS=(--talkback --talkback-mode on_demand)
    bashio::log.info "Two-way talk (speaker) enabled: on-demand WebRTC talk on the RTSP backchannel"
fi

bashio::log.info "Starting Molly&Cody bridge (camera ${DEVICE_ID}, host ${API_HOST}, imm transport, RTSP :8554)"

exec /usr/bin/avent-bridge-mc direct \
    --signing-key "${SIGNING_KEY}" \
    --sid "${SID}" \
    --ecode "${ECODE}" \
    --partner "" \
    --app-key "${MC_APP_KEY}" \
    --device-id "${PHONE_DEVICE_ID}" \
    --ch-key "${MC_CHKEY}" \
    --api-host "${API_HOST}" \
    --package "${PKG}" \
    --camera-id "${DEVICE_ID}" \
    --camera-name "${CAMERA_NAME}" \
    --cloud-transport imm \
    "${TALK_ARGS[@]}" \
    --port 8554
