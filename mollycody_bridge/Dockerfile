ARG BUILD_FROM
FROM ${BUILD_FROM}

# The architecture Supervisor is building for (amd64 | aarch64 | armv7).
# Must match a prebuilt static binary in bin/ (CGO-free, works on Alpine/musl).
ARG BUILD_ARCH

# jq parses session.json in run.sh. ffmpeg lets the stream URL's ?audio=aac add
# an AAC copy of the G.711 audio, which Home Assistant's HLS needs (HLS drops
# raw PCMU); WebRTC plays the PCMU directly without it.
RUN apk add --no-cache ffmpeg jq

COPY bin/avent-bridge-mc.${BUILD_ARCH} /usr/bin/avent-bridge-mc
COPY run.sh /run.sh
RUN chmod +x /usr/bin/avent-bridge-mc /run.sh

CMD [ "/run.sh" ]
