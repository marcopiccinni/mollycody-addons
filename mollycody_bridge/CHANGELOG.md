# Changelog

## 0.1.0

- Initial release. Single add-on for the feeder's live A/V (supersedes
  `mollycody_go2rtc`).
- imm/AES-KCP bridge for the M&C Smart Feeder 6L: serves live **video (H.264)**,
  **microphone (G.711 PCMU/8000)**, and a **two-way talk backchannel** (the
  camera speaker) as RTSP.
- **Talkback** (`talkback: true`, default): on-demand WebRTC talk — a talk
  session opens only while HA pushes mic audio to the `/backchannel` track; the
  feeder answers `PCMU/8000` (verified on the real feeder).
- Self-contained: reads `/share/mollycody/{session.json,secrets.env}` and fetches
  the device local key (`tuya.m.device.get`) and P2P password (`rtc.config.get`)
  from the cloud at start-up.
- Engine adapted from [aventproxy](https://github.com/thekoma/aventproxy) (MIT),
  patched for the Molly&Cody white-label: imm cloud transport and on-demand
  talkback exposed on the `direct` command, local-key auto-fetch, and 8 kHz
  G.711 **A-law → PCMU** transcode (the feeder sends A-law, unlike the Avent's
  16 kHz PCM).
