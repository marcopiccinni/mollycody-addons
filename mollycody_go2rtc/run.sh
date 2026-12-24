#!/usr/bin/with-contenv bashio
# shellcheck shell=bash
set -e

DEVICE_ID="$(bashio::config 'device_id')"
RESOLUTION="$(bashio::config 'resolution')"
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
    bashio::exit.nok "session file not found: ${SESSION_FILE} (put your session.json there)."
fi
if ! bashio::fs.file_exists "${SECRETS_FILE}"; then
    bashio::exit.nok "secrets file not found: ${SECRETS_FILE} (put your secrets.env there)."
fi

# The tuya source reads the secret files at runtime; paths under /share contain
# no spaces or reserved chars, so no URL-encoding is needed here.
SRC="tuya:?session=${SESSION_FILE}&secrets=${SECRETS_FILE}&device_id=${DEVICE_ID}&resolution=${RESOLUTION}"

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
    # Rotate the live stream (and snapshots) by transcoding through ffmpeg:
    # go2rtc maps #rotate=90 -> ffmpeg "transpose=1" (90 degrees clockwise).
    {
        echo "  ${STREAM}_src: \"${SRC}\""
        echo "  ${STREAM}: \"ffmpeg:${STREAM}_src#video=h264#rotate=${ROTATE}\""
    } >> "${CONFIG}"
    bashio::log.info "Camera rotation: ${ROTATE} degrees clockwise (ffmpeg transcode)"
else
    echo "  ${STREAM}: \"${SRC}\"" >> "${CONFIG}"
fi

bashio::log.info "Starting Molly&Cody go2rtc (stream '${STREAM}', device ${DEVICE_ID}, ${RESOLUTION})"
exec /usr/bin/go2rtc-mc -config "${CONFIG}"
