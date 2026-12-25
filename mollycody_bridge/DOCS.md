# Molly&Cody Bridge (video+audio) — add-on documentation

This add-on runs an **imm/AES-KCP bridge** that connects to the **M&C Smart
Feeder 6L** camera over Tuya's **native app transport** (the "imm" dialect) and
serves its **live video, microphone audio, and a two-way talk backchannel**
(the camera speaker) as a plain **RTSP** stream.

```
                      video + mic  ◀─────────────┐
HA (built-in go2rtc / camera) ──RTSP──▶ this add-on ──imm/AES-KCP──▶ feeder camera
                      talk (mic) ──backchannel──▶ │        (+ WebRTC on demand for talk)
```

It is the **single add-on** needed for the feeder's live A/V. The feeder's
**microphone only travels on the native imm transport** (the WebRTC/web dialect
negotiates the mic and then never sends it), so a plain Tuya→WebRTC bridge cannot
get it — this one speaks imm. The **speaker** rides an on-demand WebRTC talk
session that the feeder answers as `PCMU/8000` (verified on the real feeder).

> It supersedes the older `mollycody_go2rtc` add-on, which carried video and the
> speaker but **not** the microphone. You need only this one.

Engine built from [`thekoma/aventproxy`](https://github.com/thekoma/aventproxy)
(MIT) — a bridge for Philips Avent monitors, which are the same Tuya IPC stack —
with small patches for the Molly&Cody white-label and its G.711 **A-law** audio.
See `avent-bridge-mollycody/` in the research repo for the patched source and the
exact diff.

The add-on is just the **engine**. Your account secrets stay in two local files
under `/share/mollycody/` — never part of this add-on.

---

## 1. Prerequisites — the two secret files

Put these under `/share/mollycody/` on the HA host (the same two files the old
go2rtc add-on used):

- `session.json` — `{ "sid", "ecode", "host", "device_id" }`, your logged-in
  Molly&Cody (Tuya) mobile session.
- `secrets.env` — the white-label app keys: `MC_APP_KEY`, `MC_APP_SECRET`,
  `MC_CERT_SHA256`, `MC_BMP_KEY`, `MC_CHKEY`.

Both are produced by the Molly&Cody login tooling (the `mollycody-research`
repo). `secrets.env` is fixed per app build; `session.json` is refreshed by
logging in again when the session expires.

The bridge needs nothing else: it fetches the camera's **local key**
(`tuya.m.device.get`) and **P2P password** (`rtc.config.get`) from the cloud
itself at start-up.

## 2. Options

| Option | Meaning |
|--------|---------|
| `device_id` | The feeder's Tuya `devId`. |
| `camera_name` | Display name; becomes the RTSP path (`MC Feeder` → `/MC_Feeder`). |
| `talkback` | `true` (default) enables the two-way talk backchannel (speaker). |
| `session_file` | Path to `session.json` (default `/share/mollycody/session.json`). |
| `secrets_file` | Path to `secrets.env` (default `/share/mollycody/secrets.env`). |
| `log_level` | `trace` \| `debug` \| `info` \| `warn` \| `error`. |

## 3. What it serves

Once started, the add-on logs its RTSP endpoints, e.g.
`rtsp://localhost:8554/MC_Feeder`. One RTSP stream carries:

- **Video:** H.264 (main stream).
- **Microphone:** G.711 **PCMU/8000** (the feeder sends A-law; the bridge
  transcodes to μ-law for the SDP).
- **Backchannel (speaker):** a `sendonly` **PCMU/8000** track at
  `…/MC_Feeder/backchannel`. When an RTSP client pushes mic audio there, the
  bridge opens a WebRTC talk session to the feeder (on demand) and forwards it.

On the internal Home Assistant network the add-on is reachable at its Supervisor
hostname on **port 8554** (the host-mapped `8600` is only for debugging from a
PC — e.g. `ffprobe rtsp://<HA-IP>:8600/MC_Feeder`).

## 4. Wiring it into Home Assistant

### A. WebRTC — video + mic + talk (recommended)

Add the bridge to **HA's built-in go2rtc** (every modern HA ships it). Edit the
`go2rtc` config (or `configuration.yaml` → `go2rtc:`):

```yaml
go2rtc:
  streams:
    mc_feeder:
      - rtsp://<bridge-addon-hostname>:8554/MC_Feeder
```

The **WebRTC** card on `mc_feeder` plays **video + mic audio** (PCMU rides WebRTC
natively, no transcoding). Enable the card's **microphone** toggle to **talk** —
go2rtc sends your mic to the bridge's backchannel, which opens the talk session
to the feeder's speaker. The first talk after a quiet period takes a few seconds
to open (the WebRTC talk session is created on demand), so the first word or two
can be clipped; speaking stops it again and leaves the stream alone.

### B. Generic camera over HLS (video only, or video + AAC)

HA's HLS player drops raw G.711, so for the normal camera card either accept
video-only, or ask the bridge for an AAC copy of the audio (ffmpeg is in the
image):

```
rtsp://<bridge-addon-hostname>:8554/MC_Feeder?audio=aac
```

Talk (the speaker) is only available on the WebRTC path (A), not plain HLS.

> The exact `<bridge-addon-hostname>` depends on your install. For a locally
> installed add-on it is typically `local_mollycody_bridge`. From outside HA,
> use the HA host IP and the mapped port `8600`.

## 5. Session refresh

The bridge logs in with `session.json`. When the Tuya session expires, log in
again with the Molly&Cody tooling to rewrite `session.json`, then restart this
add-on to pick it up.

## 6. Credit

Engine adapted from **[aventproxy](https://github.com/thekoma/aventproxy)** by
thekoma (MIT License). Patched for the Molly&Cody white-label: imm cloud
transport and on-demand talkback exposed on the `direct` command, auto-fetch of
the device local key, and 8 kHz G.711 A-law → PCMU audio.
