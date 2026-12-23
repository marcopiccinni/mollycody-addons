ARG BUILD_FROM
FROM ${BUILD_FROM}

# The architecture Supervisor is building for (amd64 | aarch64 | armv7).
# Must match a prebuilt static binary in bin/ (CGO-free, works on Alpine/musl).
ARG BUILD_ARCH

# ffmpeg is needed by go2rtc to render JPEG snapshots (/api/frame.jpeg), used by
# the HA camera entity for thumbnails. Live video (H264 passthrough) does not
# need it, but snapshots do.
RUN apk add --no-cache ffmpeg

COPY bin/go2rtc-mc.${BUILD_ARCH} /usr/bin/go2rtc-mc
COPY run.sh /run.sh
RUN chmod +x /usr/bin/go2rtc-mc /run.sh

CMD [ "/run.sh" ]
