# Molly&Cody go2rtc — add-on documentation

This add-on brings the **M&C Smart Feeder 6L** camera into Home Assistant with
**live video, microphone and speaker**, for the `mollycody_feeder` integration.
It runs two processes:

- an **imm bridge** (`avent-bridge-mc`) that connects to the feeder over Tuya
  "imm" and serves its **video + microphone** (plus a talk backchannel for the
  speaker) as a local RTSP stream on `127.0.0.1`, and
- the **go2rtc white-label fork** in front of it, which pulls that RTSP stream
  and re-serves it as the API / RTSP / WebRTC that Home Assistant uses.

```
HA camera entity ──RTSP/snapshot/WebRTC──▶ go2rtc ──RTSP(127.0.0.1)──▶ imm bridge ──Tuya imm──▶ feeder camera
                       speaker (TTS) ──▶ go2rtc ──RTSP backchannel──▶ imm bridge ──▶ feeder speaker
```

To the integration this is the same go2rtc interface as before (API 1984, RTSP
8554, WebRTC 8555), so the integration does not change — the microphone simply
appears. The add-on is just the **engine**. Your account secrets stay in two
local files under `/share/mollycody/` — they are never part of this add-on.

> ## Plug & play — you usually don't do any of this by hand
>
> On **HA OS / Supervised**, the `mollycody_feeder` integration does everything
> for you when you add the feeder with your Molly&Cody account: it adds this
> repository, installs this add-on, **writes `session.json` and `secrets.env`**
> (it already has your login and app keys), sets `device_id`, starts the add-on,
> and points the camera/speaker at it. And when you **delete the last feeder**,
> it uninstalls the add-on, removes the repository and deletes the secret files.
>
> The rest of this page is the **manual procedure** — a reference, and the path
> for HA Container/Core (no Supervisor) or if you prefer to do it yourself.

---

## 1. Prerequisites — the two secret files

Create the folder `/share/mollycody/` on your Home Assistant host (via the
Samba or SSH/Terminal add-on) and put these two files in it:

### `/share/mollycody/secrets.env`
The OEM app signing keys (key names below; fill in **your** values):

```
MC_APP_KEY=...
MC_APP_SECRET=...
MC_CERT_SHA256=...
MC_BMP_KEY=...
MC_CHKEY=...
```

### `/share/mollycody/session.json`
Your authenticated Molly&Cody cloud session:

```json
{
  "sid": "...",
  "ecode": "...",
  "host": "https://a1-eu.mollycody.tech",
  "device_id": "..."
}
```

Both files are produced by the login tooling in the
[`mollycody-research`](https://github.com/marcopiccinni/mollycody-research)
repo. **Never commit, share, or paste these files anywhere** — they grant
access to the account.

> The `device_id` inside `session.json` is the **app-side** device id from the
> login. The **feeder's** devId goes in the add-on option `device_id` (below).

---

## 2. Install the add-on

**As a local add-on (fastest):**
1. Copy this whole folder to `/addons/mollycody_go2rtc/` on your HA host
   (via the Samba or SSH add-on).
2. Settings → Add-ons → **Add-on Store** → ⋮ → **Check for updates**.
3. Open **Local add-ons → Molly&Cody go2rtc → Install**.

(Only HA OS / Supervised support add-ons. On HA Container/Core, run the same
binary as a plain container or systemd service instead — see the repo.)

---

## 3. Configure

On the add-on **Configuration** tab:

| Option | Meaning | Example |
| --- | --- | --- |
| `device_id` | The **feeder camera's** Tuya devId | `bf1xxxxxxxxxxxxxxxxxx` |
| `resolution` | `hd` or `sd` | `hd` |
| `stream_name` | go2rtc stream name (match the integration) | `mollycody` |
| `session_file` | Path to session.json | `/share/mollycody/session.json` |
| `secrets_file` | Path to secrets.env | `/share/mollycody/secrets.env` |
| `log_level` | `trace`/`debug`/`info`/`warn`/`error` | `info` |
| `rotate` | Rotate video `0`/`90`/`180`/`270`° clockwise (mic audio is kept) | `90` |
| `talkback` | Speaker / two-way audio (on-demand) | `true` |

Save, then **Start** the add-on. Check the **Log** tab: you should see the
stream start and, when the dashboard opens the camera, `recv h264` activity.

---

## 4. Point the HA integration at the add-on

On **HA OS / Supervised** the `mollycody_feeder` integration sets this
automatically, using the add-on's Supervisor hostname. If you are wiring it by
hand (e.g. HA Container/Core, or a custom setup), set in the integration
options:

- **go2rtc URL:**  `http://<addon-host>:1984`
- **go2rtc RTSP:** `rtsp://<addon-host>:8554`
- **stream name:** the same `stream_name` as above (default `mollycody`)

`<addon-host>` is the add-on's hostname on HA OS (shown on the add-on's **Info**
tab), or your HA host IP when you run go2rtc as a plain container with the ports
published. For low-latency **WebRTC** in the dashboard you can also point Home
Assistant's built-in **go2rtc** integration at the same URL; without it, video
still works over RTSP→HLS with a few seconds of latency.

---

## 5. Notes & troubleshooting

- **Privacy switch:** while the feeder's privacy switch is ON, the camera
  entity is unavailable by design (no live view, no snapshot).
- **Video stops after a while:** the cloud session can expire. Regenerate
  `session.json` with the login tooling and restart the add-on. (Auto-refresh
  is a planned improvement.)
- **No video at all:** verify the two files exist and are valid, the
  `device_id` is the feeder's devId, the feeder is online, and ports
  1984/8554/8555 are reachable from Home Assistant.
- **Audio-in (microphone):** available. The imm bridge performs the native-app
  activation the plain web-WebRTC path could not (go2rtc#2642), so the feeder's
  mic rides the RTSP stream and plays in the HA camera (via WebRTC).
- **Speaker / two-way audio:** on-demand. A talk session to the feeder is opened
  only while audio is actually being sent (TTS or mic), so a playing lullaby is
  not interrupted. The first words of the very first talk can be clipped while
  the session opens (~5 s). Turn it off with the `talkback` option.

---

## Security

`session.json` and `secrets.env` live only in `/share` on your host and are
read by the add-on at runtime. They are **not** included in this add-on and
must never be published. This add-on image contains no account credentials.
