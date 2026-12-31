#!/usr/bin/env bash
# Build the pinned local variant.
set -euo pipefail
umask 077
here=$(cd "$(dirname "$0")" && pwd)
cd "$here/../.."
root=$PWD
rev=66259de3c8ee635aaf9512f7e33952957105d42d
pkg=de.pnposch.vela.lokal
: "${ANDROID_HOME:?Set ANDROID_HOME first}"
: "${JAVA_HOME:?Set JAVA_HOME to JDK 17}"
export PATH="$JAVA_HOME/bin:$ANDROID_HOME/build-tools/36.0.0:$PATH"
for tool in git curl tar sha256sum apksigner aapt2 zipalign; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
if ! git cat-file -e "$rev^{commit}" 2>/dev/null; then
    echo "Fetch the full history or tag v0.5.3476." >&2
    exit 1
fi
if [[ -n ${VELA_KEYSTORE_PATH:-}${VELA_KEYSTORE_PASSWORD:-}${VELA_KEY_ALIAS:-} ]]; then
    : "${VELA_KEYSTORE_PASSWORD:?Missing signing password}"
    : "${VELA_KEY_ALIAS:?Missing signing alias}"
    [[ ${VELA_KEYSTORE_PATH:-} == /* && -s $VELA_KEYSTORE_PATH ]] ||
        { echo "Use an absolute keystore path." >&2; exit 1; }
fi

out=$root/build/vela-local
mkdir -p "$out/cache"
tmp=$(mktemp -d build/vela-local/source.XXXXXXXX)
trap 'cd "$root" && rm -rf -- "$tmp"' EXIT
git archive "$rev" | tar -xf - -C "$tmp"
git apply --directory="$tmp" "$here/local.patch"
cd "$tmp"
echo '238e777fcddd7e34f9708186085def2abd6e08e658505b38718d79d74c21abd5  gradle/wrapper/gradle-wrapper.jar' | sha256sum -c -
echo 'distributionSha256Sum=bafd5ce9cfaea0fbccfdc8439a1ac42fbd4cd9c89dc9a988228d8a2639a58e6c' >> gradle/wrapper/gradle-wrapper.properties

while read -r hash path; do
    case "$path" in
        app/libs/sherpa*) tag=tts-runtime ;;
        app/libs/cronet*) tag=cronet-runtime ;;
        core/libs/*.jar) tag=obf-runtime ;;
        *) exit 1 ;;
    esac
    name=${path##*/}
    cache=$out/cache/$name
    mkdir -p "$(dirname "$path")"
    if [[ -f $cache ]] && echo "$hash  $cache" | sha256sum --status -c -; then
        cp "$cache" "$path"
    else
        curl --proto '=https' --retry 3 -fsSL \
            "https://github.com/PimpinPumpkin/Vela/releases/download/$tag/$name" -o "$path"
        echo "$hash  $path" | sha256sum -c -
        cp "$path" "$cache"
    fi
done < "$here/runtime.sha256"
sha256sum -c "$here/runtime.sha256"

./gradlew --no-daemon --max-workers=6 \
    "-Dorg.gradle.jvmargs=-Xmx${VELA_HEAP:-10g} -Dfile.encoding=UTF-8" \
    -Pkotlin.compiler.execution.strategy=in-process -PappId="$pkg" \
    -PappVersionName=0.5.3476-lokal1 -PappVersionCode=54761 :app:assembleRelease
apk=app/build/outputs/apk/release/app-release.apk
apksigner verify "$apk"
zipalign -c -P 16 4 "$apk"
aapt2 dump badging "$apk" > badging.txt
grep -F "package: name='$pkg'" badging.txt
grep -F "application-label:'Vela Lokal'" badging.txt
aapt2 dump xmltree "$apk" --file AndroidManifest.xml > manifest.txt
for value in "$pkg.fileprovider" app.vela.car.VelaCarAppService androidx.car.app.category.NAVIGATION; do
    grep -Fq "$value" manifest.txt
done
if grep -Fq REQUEST_INSTALL_PACKAGES manifest.txt; then exit 1; fi
mv "$apk" "$out/vela-lokal.apk"
(cd "$out" && sha256sum vela-lokal.apk > SHA256SUMS)
echo "Built build/vela-local/vela-lokal.apk"
