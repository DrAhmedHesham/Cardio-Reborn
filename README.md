<div align="center">

<img src="docs/icon.png" width="120" alt="Cardio Reborn icon" />

# Cardio Reborn

**Customize your Apple Wallet card artwork, on‑device, with no computer.**

A modern rebuild of [Cardio](https://github.com/cisc0disco/Cardio) — redesigned UI, a native Wallet‑style home, and a cleaned‑up engine. Installs through [TrollStore](https://github.com/opa334/TrollStore).

![Platform](https://img.shields.io/badge/platform-iOS%2015%E2%80%9316.5-0A84FF?style=flat-square)
![Install](https://img.shields.io/badge/install-TrollStore-7C6CFF?style=flat-square)
![Swift](https://img.shields.io/badge/Swift-5-F05138?style=flat-square&logo=swift&logoColor=white)
![SwiftUI](https://img.shields.io/badge/SwiftUI-UI-1D9E75?style=flat-square)
![Version](https://img.shields.io/badge/version-2.1-111111?style=flat-square)

</div>

<p align="center">
  <img src="docs/screenshots/home.png" width="31%" alt="Wallet Stack home" />
  &nbsp;&nbsp;
  <img src="docs/screenshots/detail.png" width="31%" alt="Card detail" />
  &nbsp;&nbsp;
  <img src="docs/screenshots/settings.png" width="31%" alt="Settings" />
</p>

---

## Overview

Cardio Reborn replaces the cached artwork iOS renders for your Apple Pay / Wallet cards with any image from your photo library. Everything happens **locally on the device** — no account, no network, nothing leaves your phone. It needs the elevated filesystem access that TrollStore grants; it is not a sideload‑as‑usual app (see [Why TrollStore](#why-trollstore)).

## Features

- 🃏 **Wallet‑style home** — your cards rendered in a real stacked layout, or a 2‑up grid (switchable in Settings).
- 🖼️ **Per‑card customization** — tap a card, pick any photo, apply. The card art updates after a respring.
- ↩️ **One‑tap restore** — the original artwork is backed up on first change and can be restored any time.
- 🌗 **Light / Dark / System** — the whole UI adapts and follows the device by default.
- ⚡ **Auto‑respring** (optional) — respring automatically after applying, or turn it off and respring yourself.
- 🩺 **Built‑in debug report** — e‑mail a technical report (app/iOS/device/card metadata + recent activity) with one tap.
- 🔒 **Offline & private** — no telemetry, no network calls, no third‑party code beyond a small carousel dependency.

## How it works

Wallet stores each pass under:

```
/var/mobile/Library/Passes/Cards/<uuid>.pkpass/
```

The combined card face lives in one of two formats:

| Format | File | Used by |
| :-- | :-- | :-- |
| PNG | `cardBackgroundCombined@2x.png` | Newer cards |
| PDF | `cardBackgroundCombined.pdf` | Older cards |

Applying a custom image:

1. The current art is moved aside to `…@2x.png.backup` (or `.pdf.backup`) the first time it is changed.
2. The new image is written in its place — PNG data is written directly; for the PDF format the image is rendered to a single‑page document with `PDFKit`.
3. The pass render cache (`<uuid>.cache`) is deleted so iOS regenerates the preview.
4. **SpringBoard is restarted** so Wallet re‑reads the artwork.

Card names shown in the UI are read from each pass's `pass.json` (`organizationName`). Restore simply moves the `.backup` file back and resprings.

> **Note** — this is purely cosmetic: it swaps the locally cached card image. It does not touch card data, the Secure Element, or the payment flow. The Apple Card renders dynamically and is not affected.

## Why TrollStore

The app reads and writes files under `/var/mobile/Library/Passes`, which is outside a normal app sandbox. TrollStore installs the app with the entitlements that make this possible:

```xml
<key>platform-application</key><true/>
<key>com.apple.private.security.no-container</key><true/>
```

A normally sideloaded (AltStore/Sideloadly) build is fully sandboxed and **cannot** do this, so Cardio Reborn is TrollStore‑only by design.

## Compatibility

| | |
| :-- | :-- |
| **Install method** | TrollStore |
| **Deployment target** | iOS 15.0 |
| **Tested on** | iOS 16.5 (iPhone, TrollStore) |
| **Range** | Any iOS version TrollStore can install on (the original CoreTrust path covered iOS 14.0 – 15.4.1; TrollStore extends this) |

## Install

1. Download `Cardio-Reborn.tipa` from the [latest release](../../releases/latest).
2. AirDrop it to your iPhone (or open it from Files).
3. Tap it → it opens in **TrollStore** → **Install**.
4. Launch Cardio Reborn — your Wallet cards appear in the stack.

## Build from source

Requirements: Xcode command‑line tools and [`ldid`](https://github.com/ProcursusTeam/ldid) (`brew install ldid`).

```bash
git clone https://github.com/DrAhmedHesham/Cardio-Reborn
cd Cardio-Reborn
./build-trollstore.sh
```

The script builds the app unsigned, fake‑signs the binary with `card-test/card-test.entitlements` via `ldid`, and packages `build/Cardio-Reborn.ipa` and `build/Cardio-Reborn.tipa`. A `.tipa` is just a renamed `.ipa` that TrollStore opens directly.

## Project structure

```
card-test/
  ContentView.swift      Model, CardStore, Wallet Stack / Grid home
  CardView.swift         Hero + Rail card detail, apply/restore, PDF + color helpers
  ImagePicker.swift      Photo picker, Settings, app icon mark, mail + debug report
  ObjcHelper.{h,m}       SpringBoard restart, MobileGestalt, low‑level helpers
  Assets.xcassets        App icon (fanned cards)
build-trollstore.sh      Build + fake‑sign + package .ipa/.tipa
```

## Credits

- Original [Cardio](https://github.com/cisc0disco/Cardio) by **cisc0disco**.
- [TrollStore](https://github.com/opa334/TrollStore) by **opa334**.
- Rebuilt and maintained by **[Ahmed Hesham](https://github.com/DrAhmedHesham)**.

## Disclaimer

Cardio Reborn modifies locally cached Wallet artwork for personal use. It does not alter card data or payment functionality. Use at your own risk; back up your device. Not affiliated with Apple.
