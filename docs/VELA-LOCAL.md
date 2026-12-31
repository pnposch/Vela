# Test Vela Lokal with Android Auto

[Deutsche Anleitung](VELA-LOKAL-DE.md)

This fork builds **Vela Lokal** (`de.pnposch.vela.lokal`) alongside Vela Maps. Each app keeps its own places, maps, and permissions. You can build and install it without a Play developer account.

## What worked

On a Pixel 8a running GrapheneOS, Android 17, and Android Auto 17.9.664044, Android recognized the navigation service. Google's Desktop Head Unit 2.0 over USB at 1280 × 720 listed both apps. The map worked full screen and next to TIDAL. We opened the music library. Playback, guidance volume, and the head-up display still need separate tests.

A driver confirmed Vela Lokal in Google's Android Auto on a VW ID.5. We have no controlled comparison that explains which setting made it work. [Google](https://developer.android.com/training/cars/testing) excludes Car App Library apps from the Unknown sources option. [GrapheneOS](https://grapheneos.org/usage#android-auto) documents a Play Store install requirement. A successful desktop test does not guarantee visibility in a car.

## Build on Linux

Install Bash, Git, curl, tar, sha256sum, JDK 17, and the [Android SDK Command-line Tools](https://developer.android.com/studio#command-tools) on x86-64 Linux. Adjust the first two paths and use the same terminal for all steps.

```bash
export JAVA_HOME=/path/to/jdk-17
export ANDROID_HOME="$HOME/Android/Sdk"
export PATH="$JAVA_HOME/bin:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$PATH"

sdkmanager --sdk_root="$ANDROID_HOME" "platform-tools" "platforms;android-37.0" "build-tools;36.0.0"
git clone https://github.com/pnposch/Vela.git
cd Vela
test -f scripts/vela-local/build.sh || git switch --track origin/feat/local-android-auto
bash scripts/vela-local/build.sh
```

The script extracts [Vela 0.5.3476](https://github.com/PimpinPumpkin/Vela/tree/66259de3c8ee635aaf9512f7e33952957105d42d) in a temporary directory. If your clone lacks that commit, run `git fetch https://github.com/PimpinPumpkin/Vela.git tag v0.5.3476`. The build verifies six runtime downloads and the Gradle wrapper using SHA-256. It uses up to 10 GiB of Java heap by default. Try `VELA_HEAP=6g bash scripts/vela-local/build.sh` on smaller machines.

The APK is `build/vela-local/vela-lokal.apk`. This variant targets API 36 and removes the APK updater and external voice app installer. Vela's own voices remain available. The build stays on the pinned version when upstream changes.

## Install on your phone

1. Set up Android Auto in your chosen profile. On GrapheneOS install it from the GrapheneOS App Store and configure **Settings → Apps → Sandboxed Google Play → Android Auto**.
2. Enable USB debugging in Android developer options. Unlock the phone, connect a USB data cable, and approve your computer. If several devices are connected, select one with `export ANDROID_SERIAL=SERIAL`.
3. Run these commands from the repository root.

```bash
adb devices
bash scripts/vela-local/phone.sh status
bash scripts/vela-local/phone.sh install
```

The script checks the APK checksum and signature, installs only if absent, starts the app, and queries its navigation service. Look for `de.pnposch.vela.lokal/app.vela.car.VelaCarAppService`. Allow location for navigation. If ADB reports `unauthorized`, unlock the phone and confirm the prompt.

## Try it while parked

Connect the phone to the car's Android Auto USB port. On a VW, pick Android Auto in **App-Connect**. If AARE is installed, choose Google's Android Auto for this test. Check **Customize launcher** on the phone. Open **Vela Lokal** on the car screen, search for a destination, and preview the route. To test split screen, open TIDAL in the same profile and switch to the dashboard.

If the app appears only in the simulator, check its install source. Google documents internal Play testing for real vehicles.

## Optional desktop preview

Install Google's [Desktop Head Unit](https://developer.android.com/training/cars/testing/dhu).

```bash
sdkmanager --sdk_root="$ANDROID_HOME" "extras;google;auto"
```

1. Connect the unlocked phone to the computer. Tap **Version** ten times in Android Auto settings to enable developer mode. This is separate from USB debugging.
2. Select **Start head unit server** in the overflow menu. Check that Android Auto allows adding new cars.
3. Run `bash scripts/vela-local/phone.sh dhu`. Follow any prompts on your phone. On Fedora, install `libcxx` and `libcxxabi` if the corresponding libraries are missing.
4. Type `quit` to exit. The script removes its temporary ADB forwarding rule. Stop the head unit server in the same menu and restore your debugging settings.

## Keep your signing key

Local releases use the Android debug key by default. For long-term use, set `VELA_KEYSTORE_PATH` (absolute path), `VELA_KEY_ALIAS`, and `VELA_KEYSTORE_PASSWORD` before the first build. Keep credentials outside the repository. To update an existing copy, check the active profile and use the same key.

```bash
adb install -r --user "$(adb shell am get-current-user | tr -d '\r')" build/vela-local/vela-lokal.apk
```

If you see `INSTALL_FAILED_UPDATE_INCOMPATIBLE`, locate your original signing key. Uninstalling deletes the app's local data.
