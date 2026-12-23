# Molly&Cody go2rtc (Home Assistant add-on)

Runs the **go2rtc white-label fork** that speaks the Molly&Cody (Tuya "Thing")
WebRTC/MQTT protocol, so the **M&C Smart Feeder** camera's live video and
speaker work in Home Assistant via the `mollycody_feeder` integration.

- **Engine only** — your account secrets (`session.json`, `secrets.env`) stay
  in `/share/mollycody/` and are never part of this add-on.
- Ships prebuilt static binaries for `amd64`, `aarch64`, `armv7`.
- Exposes go2rtc API (1984), RTSP (8554) and WebRTC (8555).

See [`DOCS.md`](DOCS.md) for setup, configuration, and the HA integration
wiring. Microphone audio-in is not available (see go2rtc#2642); video and
speaker are.
