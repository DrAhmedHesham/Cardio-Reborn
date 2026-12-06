<div align="center">

<img src="docs/icon.png" width="118" alt="Cardio Reborn icon" />

# Cardio Reborn

Change the artwork on your Apple Wallet cards using any photo on your phone. Everything runs on the device and nothing gets uploaded anywhere. Installs through [TrollStore](https://github.com/opa334/TrollStore).

![Platform](https://img.shields.io/badge/platform-iOS%2015%20to%2016.5-0A84FF?style=flat-square)
![Install](https://img.shields.io/badge/install-TrollStore-7C6CFF?style=flat-square)
![Swift](https://img.shields.io/badge/Swift-5-F05138?style=flat-square&logo=swift&logoColor=white)
![Version](https://img.shields.io/badge/version-2.1-111111?style=flat-square)

</div>

<p align="center">
  <img src="docs/screenshots/home.png" width="31%" alt="Home" />
  &nbsp;&nbsp;
  <img src="docs/screenshots/detail.png" width="31%" alt="Card detail" />
  &nbsp;&nbsp;
  <img src="docs/screenshots/settings.png" width="31%" alt="Settings" />
</p>

## What it is

This is a rebuild of [Cardio](https://github.com/cisc0disco/Cardio) with a new interface and a cleaner engine. It shows your Wallet cards in a stacked layout like Wallet itself, lets you tap one and replace its picture with any photo, and puts the original back whenever you want. There is no account, no sign in, and no network. It only touches the cached card image on your own phone.

## Features

* Your cards shown in a real stacked layout, or a grid if you prefer. You can switch in Settings.
* Tap a card, pick a photo, and apply it. The card updates after a respring.
* The original artwork is saved the first time you change a card, so you can restore it with one tap.
* Light, dark, or system appearance. It follows the device by default.
* Optional auto respring after applying, or turn it off and respring yourself.
* A built in debug report you can email if something goes wrong. It includes the app version, iOS version, device model, and how many cards were found. No personal data.

## How it works

Wallet keeps each pass in its own folder:

```
/var/mobile/Library/Passes/Cards/<uuid>.pkpass/
```

The card face is stored as one of two files:

| File | Used by |
| :-- | :-- |
| `cardBackgroundCombined@2x.png` | newer cards |
| `cardBackgroundCombined.pdf` | older cards |

When you apply a photo, the app moves the current file aside to a `.backup` copy the first time, then writes your image in its place. PNG cards get the image written straight in. PDF cards get the image rendered into a one page document with PDFKit. After that the app clears the pass preview cache and restarts SpringBoard so Wallet reads the new picture. Restore just moves the backup file back.

The names you see on each card come from the pass's own `pass.json`. None of this changes card data, the Secure Element, or anything to do with payments. It swaps a picture, nothing more. The Apple Card draws itself dynamically and is not affected.

## Why it needs TrollStore

The card files live under `/var/mobile/Library/Passes`, which a normal app cannot reach. TrollStore installs the app with the entitlements that let it read and write there:

```xml
<key>platform-application</key><true/>
<key>com.apple.private.security.no-container</key><true/>
```

A regular sideloaded build (AltStore, Sideloadly) is sandboxed and cannot do this, so the app is TrollStore only.

## Compatibility

Works on any iOS version TrollStore can install on. The original Cardio relied on the CoreTrust bug that covered iOS 14.0 to 15.4.1, but through TrollStore it runs on newer versions too. I build and test on iOS 16.5. The deployment target is iOS 15.0.

## Installing

1. Grab `Cardio-Reborn.tipa` from the [latest release](../../releases/latest).
2. AirDrop it to your iPhone, or open it from Files.
3. Tap it, let it open in TrollStore, and install.
4. Open Cardio Reborn and your cards show up in the stack.

## Building it yourself

You need the Xcode command line tools and [`ldid`](https://github.com/ProcursusTeam/ldid) (`brew install ldid`).

```bash
git clone https://github.com/DrAhmedHesham/Cardio-Reborn
cd Cardio-Reborn
./build-trollstore.sh
```

The script builds the app, fake signs the binary with the entitlements in `card-test/card-test.entitlements` using `ldid`, and writes `build/Cardio-Reborn.ipa` and `build/Cardio-Reborn.tipa`. A `.tipa` is just a renamed `.ipa` that TrollStore opens on its own.

## What is in the project

```
card-test/
  ContentView.swift      model, card scanning, the home screen
  CardView.swift         the card detail view and the apply/restore logic
  ImagePicker.swift      photo picker, Settings, the icon mark, mail and debug report
  ObjcHelper.{h,m}       SpringBoard restart and other low level bits
  Assets.xcassets        the app icon
build-trollstore.sh      build, sign, and package
```

## Credits

The original Cardio is by [cisc0disco](https://github.com/cisc0disco/Cardio). TrollStore is by [opa334](https://github.com/opa334/TrollStore). This rebuild is by [Ahmed Hesham](https://github.com/DrAhmedHesham).

## A note

This changes a cached picture for your own personal use. It does not touch your card details or how payments work. Back up your device and use it at your own risk. Not affiliated with Apple.
