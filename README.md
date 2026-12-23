# Molly&Cody add-ons for Home Assistant

A Home Assistant **add-on repository** for the Molly&Cody Smart Feeder.

## Add this repository

Settings → Add-ons → **Add-on Store** → ⋮ (top right) → **Repositories** →
paste:

```
https://github.com/marcopiccinni/mollycody-addons
```

Then install **Molly&Cody go2rtc** from the store.

> If you use the **`mollycody_feeder` integration** on **Home Assistant OS /
> Supervised**, you normally don't need to do any of this by hand: the
> integration adds this repository and installs, configures and starts the
> add-on for you (plug & play). This repo is here so Supervisor can fetch the
> add-on, and for manual installs.

## Add-ons

### [Molly&Cody go2rtc](./mollycody_go2rtc)
The go2rtc white-label fork that speaks the Molly&Cody (Tuya "Thing")
WebRTC/MQTT protocol, so the feeder camera's **live video** and **speaker**
work in Home Assistant. Your account secrets stay in local files under
`/share/mollycody/` and are never part of this repository.
