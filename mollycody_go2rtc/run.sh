#!/usr/bin/with-contenv bashio
# shellcheck shell=bash
#
# Molly&Cody camera add-on. Internally it runs two processes:
#
#   1. avent-bridge-mc (imm bridge)  — connects to the feeder over Tuya "imm"
#      and serves its LIVE VIDEO + MICROPHONE as a local RTSP stream, plus an
#      RTSP backchannel for talk (speaker). Listens on 127.0.0.1 only.
#   2. go2rtc-mc                      — sits in front of the bridge: pulls that
#      RTSP stream and re-serves it as the API/RTSP/WebRTC that Home Assistant
#      talks to (snapshots, dashboard video, and speaker TTS pushed to the
#      bridge's backchannel). This is the interface the mollycody_feeder
#      integration already uses, so the integration itself does not change.
#
# Everything is wired automatically by the integration; you normally never edit
# these options by hand.
set -e

DEVICE_ID="$(bashio::config 'device_id')"
RESOLUTION="$(bashio::config 'resolution')"   # kept for integration compat; imm is HD
STREAM="$(bashio::config 'stream_name')"
SESSION_FILE="$(bashio::config 'session_file')"
SECRETS_FILE="$(bashio::config 'secrets_file')"
LOG_LEVEL="$(bashio::config 'log_level')"
ROTATE="$(bashio::config 'rotate')"

# --- validation -----------------------------------------------------------
if [ -z "${DEVICE_ID}" ]; then
    bashio::exit.nok "device_id is empty. Set the feeder's Tuya devId in the add-on options."
fi
if ! bashio::fs.file_exists "${SESSION_FILE}"; then
    bashio::exit.nok "session file not found: ${SESSION_FILE} (the mollycody_feeder integration writes it)."
fi
if ! bashio::fs.file_exists "${SECRETS_FILE}"; then
    bashio::exit.nok "secrets file not found: ${SECRETS_FILE} (the mollycody_feeder integration writes it)."
fi

# --- secrets (OEM app keys, local only) -----------------------------------
# shellcheck disable=SC1090
set -a; . "${SECRETS_FILE}"; set +a
for v in MC_APP_KEY MC_APP_SECRET MC_CERT_SHA256 MC_BMP_KEY MC_CHKEY; do
    if [ -z "${!v:-}" ]; then
        bashio::exit.nok "secret ${v} missing from ${SECRETS_FILE}."
    fi
done

# --- session (login) ------------------------------------------------------
SID="$(jq -r '.sid // ""' "${SESSION_FILE}")"
ECODE="$(jq -r '.ecode // ""' "${SESSION_FILE}")"
PHONE_ID="$(jq -r '.device_id // ""' "${SESSION_FILE}")"
HOST="$(jq -r '.host // "https://a1.tuyaeu.com"' "${SESSION_FILE}")"
API_HOST="${HOST#https://}"; API_HOST="${API_HOST#http://}"; API_HOST="${API_HOST%%/*}"
if [ -z "${SID}" ] || [ -z "${ECODE}" ]; then
    bashio::exit.nok "session file ${SESSION_FILE} has no sid/ecode (re-run the integration login)."
fi

PKG="and.mollycody.app01"
SIGNING_KEY="${PKG}_${MC_CERT_SHA256}_${MC_BMP_KEY}_${MC_APP_SECRET}"

# --- 1) imm bridge: video + mic + talk backchannel, internal RTSP ---------
BRIDGE_PORT=18554
BRIDGE_PATH="MC_Feeder"
# Talkback (speaker / two-way audio) ON by default. On-demand + lan-talk: a talk
# rides the stream's own imm session (command 8, as the app's own talk button),
# with no second camera session and no cloud. The feeder sustains only one
# session at a time, so a separate webrtc talk session knocked out the live
# stream (disconnect/reconnect loop); command 8 on the open session avoids that
# and opens instantly (no handshake). The integration does not set this option,
# so "absent" must mean ON; only an explicit talkback:false turns it off.
TALK_ARGS=(--talkback --talkback-mode on_demand --lan-talk)
if bashio::config.has_value 'talkback' && ! bashio::config.true 'talkback'; then
    TALK_ARGS=()
    bashio::log.info "Talkback disabled by option; speaker / two-way audio off."
fi

bashio::log.info "Starting Molly&Cody imm bridge on internal rtsp :${BRIDGE_PORT} (device ${DEVICE_ID})"
/usr/bin/avent-bridge-mc direct \
    --signing-key "${SIGNING_KEY}" \
    --sid "${SID}" --ecode "${ECODE}" --partner "" \
    --app-key "${MC_APP_KEY}" --device-id "${PHONE_ID}" --ch-key "${MC_CHKEY}" \
    --api-host "${API_HOST}" --package "${PKG}" \
    --camera-id "${DEVICE_ID}" --camera-name "MC Feeder" \
    --cloud-transport imm "${TALK_ARGS[@]}" \
    --port "${BRIDGE_PORT}" &
BRIDGE_PID=$!

# --- 2) go2rtc: API/RTSP/WebRTC in front of the bridge --------------------
SRC="rtsp://127.0.0.1:${BRIDGE_PORT}/${BRIDGE_PATH}"
CONFIG="/tmp/go2rtc.yaml"
cat > "${CONFIG}" <<EOF
log:
  level: ${LOG_LEVEL}
api:
  listen: ":1984"
rtsp:
  listen: ":8554"
webrtc:
  listen: ":8555"
streams:
EOF

if [ -n "${ROTATE}" ] && [ "${ROTATE}" != "0" ]; then
    # Rotate the video through ffmpeg (go2rtc maps #rotate=90 -> transpose=1,
    # 90 degrees clockwise) and COPY the microphone audio through untouched, so
    # the rotated dashboard stream still carries the feeder's mic. The speaker
    # (TTS) targets "<stream>_src" — the un-rotated source that holds the
    # bridge's talk backchannel — which the integration already does for you.
    {
        echo "  ${STREAM}_src: \"${SRC}\""
        echo "  ${STREAM}: \"ffmpeg:${STREAM}_src#video=h264#audio=copy#rotate=${ROTATE}\""
    } >> "${CONFIG}"
    bashio::log.info "Camera rotation: ${ROTATE} degrees clockwise (ffmpeg; mic audio passed through)"
else
    echo "  ${STREAM}: \"${SRC}\"" >> "${CONFIG}"
fi

bashio::log.info "Starting go2rtc (stream '${STREAM}') in front of the bridge"
/usr/bin/go2rtc-mc -config "${CONFIG}" &
GO2RTC_PID=$!

# If either process exits, take the whole add-on down so Supervisor restarts it
# cleanly (a half-dead add-on with only one process is worse than a restart).
term() {
    kill "${BRIDGE_PID}" "${GO2RTC_PID}" 2>/dev/null || true
}
trap term EXIT INT TERM

wait -n || true
bashio::log.warning "A child process exited; stopping the add-on for a clean restart."
exit 1
