# Molly&Cody Bridge (video+audio)

Home Assistant add-on that serves the **M&C Smart Feeder 6L** camera's **live
video, microphone, and two-way talk** (the speaker) over Tuya's native
**imm/AES-KCP** transport — the only path that carries the camera's mic. It is
the **single add-on** for the feeder's live A/V (it supersedes `mollycody_go2rtc`).

- **Video:** H.264 · **Mic:** G.711 PCMU/8000 · **Speaker:** on-demand WebRTC talk
- RTSP: `rtsp://<addon>:8554/MC_Feeder` (+ `/backchannel` for talk; `?audio=aac` for HLS)
- Reads `/share/mollycody/{session.json,secrets.env}`; fetches the device local
  key and P2P password from the cloud itself.

See [DOCS.md](DOCS.md) for setup and Home Assistant wiring.

Engine adapted from [aventproxy](https://github.com/thekoma/aventproxy) (MIT).
