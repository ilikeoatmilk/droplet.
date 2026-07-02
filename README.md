<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/logo-dark.png">
    <source media="(prefers-color-scheme: light)" srcset="assets/logo-light.png">
    <img alt="Droplet" src="assets/logo-light.png" width="360">
  </picture>
</p>

<p align="center">
  <img alt="" src="assets/banner-scroll.svg" width="100%">
</p>

A tiny macOS menu bar player for Spotify — live album art, colors extracted from the artwork, and playback controls, all from a single click on the menu bar.

## Requirements

- macOS 15 (Sequoia) or later
- [Spotify for Mac](https://www.spotify.com/download) installed and signed in

Droplet is a menu bar utility only — it has no Dock icon and doesn't appear in the app switcher.

## Download

Grab the latest `Droplet.dmg` from the [Releases](../../releases) page, open it, and drag `Droplet.app` onto the `Applications` shortcut inside.

### First launch (important)

Droplet isn't notarized by Apple (that requires a paid developer account), so macOS will initially refuse to open it:

> "Droplet.app" can't be opened because Apple cannot check it for malicious software.

To open it anyway:

1. **Right-click** (or Control-click) `Droplet.app` and choose **Open**.
2. In the dialog that appears, click **Open** again.

You only need to do this once — after that it opens normally. (Alternatively: **System Settings → Privacy & Security**, scroll down, and click **Open Anyway** next to the Droplet notice.)

The first time Droplet tries to read what's playing, macOS will also ask for permission to let Droplet control Spotify — click **OK**/**Allow**. This is required for it to work.

## Features

- Live album art with smooth crossfade between tracks
- Accent color extracted from the current artwork, used throughout the UI
- Play / pause / next / previous / seek / volume, synced with Spotify every second
- Scrolling title for long track names
- First-launch onboarding that checks whether Spotify is installed

## Building from source

```
git clone <this repo>
cd droplet
xcodegen generate   # regenerates Droplet.xcodeproj from project.yml
open Droplet.xcodeproj
```

Build and run the `Canvaz` scheme (Xcode's target name predates the app's public name, "Droplet" — see `project.yml`). Requires [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`) if you change `project.yml`; the checked-in `.xcodeproj` is enough to just build and run as-is.

## How it works

Droplet has no Spotify developer credentials and doesn't use Spotify's Web API — it talks to the Spotify app directly via AppleScript, polling once a second for the current track, position, and playback state. This is why Spotify needs to be installed and running.

## License

MIT — see [LICENSE](LICENSE).
