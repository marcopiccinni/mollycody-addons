# Molly&Cody go2rtc (Home Assistant add-on)

Brings the **M&C Smart Feeder** camera into Home Assistant — **live video,
microphone and speaker** — for the `mollycody_feeder` integration.

Internally it runs two processes:

- an **imm bridge** that connects to the feeder over Tuya "imm" and serves its
  **video + microphone** (and a talk backchannel for the speaker) as a local
  RTSP stream, and
- the **go2rtc white-label fork** in front of it, which re-serves that stream as
  the API / RTSP / WebRTC that Home Assistant uses (snapshots, dashboard video,
  and speaker TTS forwarded to the bridge's backchannel).

To the integration this looks exactly like before (same go2rtc API on 1984,
RTSP on 8554, WebRTC on 8555), so the integration itself does not change — the
microphone simply appears.

- **Engine only** — your account secrets (`session.json`, `secrets.env`) stay
  in `/share/mollycody/` and are never part of this add-on.
- Ships prebuilt static binaries for `amd64`, `aarch64`, `armv7`.
- **Installed and configured automatically** by the Molly&Cody integration
  (plug & play); the manual steps in [`DOCS.md`](DOCS.md) are only for HA
  Container/Core or if you prefer to wire it yourself.
