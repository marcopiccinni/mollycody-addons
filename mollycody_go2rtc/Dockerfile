ARG BUILD_FROM
FROM ${BUILD_FROM}

# The architecture Supervisor is building for (amd64 | aarch64 | armv7).
# Must match a prebuilt static binary in bin/ (CGO-free, works on Alpine/musl).
ARG BUILD_ARCH

# ffmpeg: go2rtc uses it for JPEG snapshots (/api/frame.jpeg), for rotation, and
#   to transcode speaker TTS to the backchannel codec. Live video (H264
#   passthrough) does not need it, but those do.
# jq:     run.sh parses the session.json written by the integration.
RUN apk add --no-cache ffmpeg jq

# Two binaries: the imm bridge (video + mic + talk) behind go2rtc (HA interface).
COPY bin/avent-bridge-mc.${BUILD_ARCH} /usr/bin/avent-bridge-mc
COPY bin/go2rtc-mc.${BUILD_ARCH} /usr/bin/go2rtc-mc
COPY run.sh /run.sh
RUN chmod +x /usr/bin/avent-bridge-mc /usr/bin/go2rtc-mc /run.sh

CMD [ "/run.sh" ]
