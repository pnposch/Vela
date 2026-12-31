# Vela Lokal mit Android Auto

[English](VELA-LOCAL.md)

Mit diesem Fork kannst du **Vela Lokal** auf einem Linux-Rechner bauen, neben Vela Maps installieren und in Googles Android Auto testen. Die lokale Variante hat eine eigene Paket-ID (`de.pnposch.vela.lokal`). Favoriten, Offlinekarten und Berechtigungen bleiben in der jeweiligen App. Für den lokalen Build brauchst du kein Play-Entwicklerkonto.

## Was funktioniert hat

| Test | Ergebnis |
| --- | --- |
| Pixel 8a mit GrapheneOS, Android 17 und Android Auto 17.9.664044 | Die APK startete. Android erkannte den Navigationsdienst. |
| Googles Desktop Head Unit 2.0 über USB, 1280 × 720 | Der Launcher zeigte Vela Maps und Vela Lokal. Die Karte lief im Vollbild und neben TIDAL. Die TIDAL-Bibliothek ließ sich öffnen. |
| VW ID.5 | Ein Nutzer bestätigte Vela Lokal in Googles Android Auto. Welche Einstellung dafür ausschlaggebend war, ist offen. |

**Die Anzeige im Auto hängt von der jeweiligen Installation ab.** Laut [Google](https://developer.android.com/training/cars/testing) gilt die Entwickleroption „Unbekannte Quellen“ für die von Vela verwendete Car App Library nicht. [GrapheneOS](https://grapheneos.org/usage#android-auto) nennt die Installation aus dem Play Store als Voraussetzung. Der Fahrzeugbericht belegt einen Einzelfall. Der Simulator kann auch Apps anzeigen, die im Auto fehlen.

## 1. Rechner vorbereiten

Du brauchst Linux x86-64, Bash, Git, curl, tar, sha256sum, ein JDK 17 und die [Android SDK Command-line Tools](https://developer.android.com/studio#command-tools). Passe die ersten beiden Pfade an. Führe die Befehle im selben Terminal aus.

```bash
export JAVA_HOME=/pfad/zum/jdk-17
export ANDROID_HOME="$HOME/Android/Sdk"
export PATH="$JAVA_HOME/bin:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$PATH"

sdkmanager --sdk_root="$ANDROID_HOME" "platform-tools" "platforms;android-37.0" "build-tools;36.0.0"
git clone https://github.com/pnposch/Vela.git
cd Vela
test -f scripts/vela-local/build.sh || git switch --track origin/feat/local-android-auto
bash scripts/vela-local/build.sh
```

Der erste Build lädt Gradle, die Maven-Abhängigkeiten und sechs zusätzliche Bibliotheken. Das Skript prüft die sechs Downloads und den Gradle-Wrapper per SHA-256. Für den Build stehen standardmäßig bis zu 10 GiB Java-Heap zur Verfügung. Bei weniger Arbeitsspeicher kannst du etwa `VELA_HEAP=6g bash scripts/vela-local/build.sh` ausprobieren.

Die fertige APK liegt in `build/vela-local/vela-lokal.apk`. Das Skript baut [Vela 0.5.3476](https://github.com/PimpinPumpkin/Vela/tree/66259de3c8ee635aaf9512f7e33952957105d42d) in einem temporären Verzeichnis. Es setzt die Ziel-API auf 36 und entfernt die APK-Selbstaktualisierung und den Installer für externe Sprach-Apps. Velas eigene Stimmen bleiben verfügbar. Neue Änderungen auf `main` fließen nicht automatisch ein.

## 2. Auf dem Handy installieren

1. Prüfe, ob Googles Android Auto mit dem Auto funktioniert. Auf GrapheneOS installierst du Android Auto über den GrapheneOS App Store und richtest die Berechtigungen unter **Einstellungen → Apps → Sandboxed Google Play → Android Auto** ein.
2. Aktiviere USB-Debugging in den Android-Entwickleroptionen. Entsperre das Handy, verbinde es per Datenkabel mit dem Rechner und bestätige den Computer auf dem Handy. Bleib im Profil, in dem du Android Auto verwendest.
3. Prüfe das Gerät und installiere Vela Lokal.

```bash
adb devices
bash scripts/vela-local/phone.sh status
bash scripts/vela-local/phone.sh install
```

Bei mehreren Geräten wählst du vorab mit `export ANDROID_SERIAL=GERAETENUMMER` eines aus. Die Installation prüft Signatur und Prüfsumme, lässt eine vorhandene Version intakt, startet die App und fragt ihren Navigationsdienst ab. Die Ausgabe sollte `de.pnposch.vela.lokal/app.vela.car.VelaCarAppService` enthalten. Öffne die Karte und erlaube den Standort für die Navigation. TIDAL kannst du separat im selben Profil installieren.

## 3. Im geparkten Auto testen

Trenne das Handy vom Rechner und verbinde es per Datenkabel mit dem Android-Auto-Anschluss des Fahrzeugs. Wähle im VW unter **App-Connect** Android Auto. Falls zusätzlich AARE installiert ist, wähle für den Versuch Googles Android Auto. Prüfe am Handy unter **Android Auto → Launcher anpassen**, ob Vela Lokal vorhanden und eingeblendet ist.

Öffne **Vela Lokal** auf dem Fahrzeugdisplay. Prüfe die Zielsuche und Routenvorschau. Öffne anschließend TIDAL und wechsle zur geteilten Ansicht. Prüfe Ansagen und Lautstärkeabsenkung separat. Im Simulator haben wir die Musikbibliothek geöffnet und keine Wiedergabe gestartet.

## 4. Optional am Rechner testen

Mit der [Desktop Head Unit](https://developer.android.com/training/cars/testing/dhu) kannst du die Autoansicht auch ohne Fahrzeug prüfen.

```bash
sdkmanager --sdk_root="$ANDROID_HOME" "extras;google;auto"
```

1. Schließe das entsperrte Handy wieder am Rechner an. Tippe in den Android-Auto-Einstellungen zehnmal auf **Version**, um den Android-Auto-Entwicklermodus zu aktivieren. Dieser ist unabhängig vom USB-Debugging.
2. Wähle im Dreipunktmenü **Headunit-Server starten**. Das Hinzufügen neuer Autos muss erlaubt sein.
3. Starte im Projektordner `bash scripts/vela-local/phone.sh dhu`. Bestätige gegebenenfalls die Hinweise auf dem Handy. Öffne Vela Lokal im Launcher.
4. Beende den Simulator mit `quit`. Das Skript entfernt seine ADB-Weiterleitung. Stoppe den Headunit-Server im Dreipunktmenü und stelle deine bisherigen Debugging-Einstellungen wieder her.

## Wenn etwas fehlt

| Beobachtung | Nächster Schritt |
| --- | --- |
| `adb devices` meldet `unauthorized` | Handy entsperren und die USB-Freigabe bestätigen. Bei leerer Liste Datenkabel und USB-Port prüfen. |
| Der Build findet den Commit nicht | Im Fork `git fetch https://github.com/PimpinPumpkin/Vela.git tag v0.5.3476` ausführen. |
| Unter Fedora fehlen `libc++.so.1` oder `libc++abi.so.1` | Die Pakete `libcxx` und `libcxxabi` installieren. |
| Der Simulator bricht beim Verbindungsaufbau ab | Headunit-Server und USB-Freigabe prüfen, dann den Simulator neu starten. |
| Die App fehlt nur im Auto | Installationsquelle prüfen. Google beschreibt interne Play-Tests als offiziellen Weg. Der Simulator allein bestätigt die Freigabe nicht. |

## Eigene Updates

Ohne eigene Signatur verwendet der lokale Build den Android-Debugschlüssel. Für dauerhafte Installationen vor dem ersten Build einen eigenen Schlüssel über `VELA_KEYSTORE_PATH` (absoluter Pfad), `VELA_KEY_ALIAS` und `VELA_KEYSTORE_PASSWORD` bereitstellen. Bewahre Schlüssel und Passwort außerhalb des Repositories auf.

Mit demselben Schlüssel kannst du die App gezielt aktualisieren. Prüfe das aktive Profil vor dem Ausführen.

```bash
adb install -r --user "$(adb shell am get-current-user | tr -d '\r')" build/vela-local/vela-lokal.apk
```

Bei `INSTALL_FAILED_UPDATE_INCOMPATIBLE` zuerst den ursprünglichen Signierschlüssel prüfen. Eine Deinstallation löscht die lokalen App-Daten.
