# Cardio

![87](https://user-images.githubusercontent.com/29115431/193304861-3eb9f323-8d9e-46d9-a539-26565a655832.png)

App for changing Apple Pay / Wallet card images, installed through TrollStore https://github.com/opa334/TrollStore

Originally the install relied on the CoreTrust bug (iOS 14.0 – 15.4.1 / 15.5b4). When installed with TrollStore the required entitlements are granted on install, so it runs on newer versions too — tested on iOS 16.5.

## Building a TrollStore package

```
./build-trollstore.sh
```

This builds the app, fake-signs the binary with `card-test/card-test.entitlements` (sandbox escape) using `ldid`, and produces `build/Cardio-Reborn.ipa` and `build/Cardio-Reborn.tipa`. AirDrop the `.tipa` to your device and TrollStore will open it directly. Requires Xcode command line tools and `ldid` (`brew install ldid`).
