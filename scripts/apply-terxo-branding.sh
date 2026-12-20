#!/bin/bash
# Terxo V0.1 branding (build #3 retry: build #2 failed on a transient
# cairographics.org download timeout for pixman, not a code error),
# run by build-termux.sh after patch_apps/patch_bootstraps
# when --plugin terxo is used. Working directory: generator repo root,
# with termux-apps-main/ and termux-packages-main/ already downloaded+patched.
set -e -u -o pipefail

APP="termux-apps-main/termux-app"
RES="$APP/app/src/main/res"

echo "[*] Applying Terxo branding"

# Download mirrors for flaky upstream hosts (same files, checksum-verified
# by the package build itself). Builds #2/#3 died on cairographics.org
# pixman timeouts; Build #4 died on web.mit.edu krb5 timeouts while
# building openssh. Sed (not patch) so upstream URL wording changes
# do not silently break the fix.
for f in termux-packages-main/packages/libpixman/build.sh; do
    [ -f "$f" ] && sed -i 's|https://www\.cairographics\.org/releases/|https://www.x.org/releases/individual/lib/|; s|https://cairographics\.org/releases/|https://www.x.org/releases/individual/lib/|' "$f"
done
for f in termux-packages-main/packages/krb5/build.sh; do
    [ -f "$f" ] && sed -i 's|https://web\.mit\.edu/kerberos/dist/|https://kerberos.org/dist/|' "$f"
done

# Build #5 died on mirrors.kernel.org (gawk, while building apt).
# Point every GNU download at ftp.gnu.org instead.
grep -rl 'mirrors\.kernel\.org/gnu' termux-packages-main/packages/*/build.sh 2>/dev/null | \
    xargs -r sed -i 's|https://mirrors\.kernel\.org/gnu/|https://ftp.gnu.org/gnu/|g'

# Build #6 died on Maven Central HTTP 429 (rate limit) while building
# termux-am. Use Google's official Maven Central mirror instead, both
# for termux-am's downloaded source and for the Terxo app build itself.
AM_BUILD="termux-packages-main/packages/termux-am/build.sh"
if [ -f "$AM_BUILD" ] && ! grep -q 'maven-central.storage-download' "$AM_BUILD"; then
    python3 - "$AM_BUILD" <<'PYEOF'
import pathlib, sys
p = pathlib.Path(sys.argv[1]); s = p.read_text()
inject = """\t# Terxo: Maven Central mirror (429 rate-limit workaround)
\tfind "$TERMUX_PKG_SRCDIR" -name '*.gradle' -o -name '*.gradle.kts' | while read -r f; do
\t\tsed -i "s|mavenCentral()|maven { url 'https://maven-central.storage-download.googleapis.com/maven2' }|g" "$f"
\tdone
"""
s = s.replace("termux_step_post_get_source() {\n", "termux_step_post_get_source() {\n" + inject, 1)
p.write_text(s)
PYEOF
fi
find termux-apps-main -name '*.gradle' -o -name '*.gradle.kts' 2>/dev/null | while read -r f; do
    sed -i "s|mavenCentral()|maven { url 'https://maven-central.storage-download.googleapis.com/maven2' }|g" "$f"
done
# Old SourceForge hosts -> current CDN host
grep -rl 'prdownloads\.sourceforge\.net' termux-packages-main/packages/*/build.sh 2>/dev/null | \
    xargs -r sed -i 's|prdownloads\.sourceforge\.net|downloads.sourceforge.net|g'

# App label + version
sed -i -e 's|>com\.j4k\.terxo<|>Terxo<|g' -e 's|ENTITY TERMUX_APP_NAME "Termux"|ENTITY TERMUX_APP_NAME "Terxo"|' \
    "$RES/values/strings.xml"
sed -i -E 's|versionName "[^"]+"|versionName "0.1.0-beta"|' "$APP/app/build.gradle"

# Launcher icons (Bold T Cursor), generated so the repo needs no binaries
python3 scripts/generate_icons.py "$RES"

# Adaptive icon: forest-green background + vector Bold T foreground
for f in ic_launcher.xml ic_launcher_round.xml; do
    cat > "$RES/mipmap-anydpi-v26/$f" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/terxo_launcher_background"/>
    <foreground android:drawable="@drawable/ic_foreground"/>
</adaptive-icon>
EOF
done
grep -q 'terxo_launcher_background' "$RES/values/colors.xml" || \
    sed -i 's|</resources>|    <color name="terxo_launcher_background">#0B3D2E</color>\n</resources>|' "$RES/values/colors.xml"
cat > "$RES/drawable/ic_foreground.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp" android:height="108dp"
    android:viewportWidth="1024" android:viewportHeight="1024">
    <path android:fillColor="#FFFFFF"
        android:pathData="M270,300 h484 v120 h-484 z M455,420 h115 v325 h-115 z"/>
    <path android:fillColor="#2EE66B"
        android:pathData="M625,645 h145 v100 h-145 z"/>
</vector>
EOF

# Install the `terxo` helper command on first shell start via bash.bashrc.
# (V0.1 has no Terxo apt repository yet, so the helper ships in bootstrap
# through the bash package instead of its own .deb.)
BASHRC="termux-packages-main/packages/bash/etc-bash.bashrc"
if ! grep -q 'Terxo V0.1 helper' "$BASHRC"; then
    {
        echo ''
        echo '# Terxo V0.1 helper: install the terxo command once'
        echo 'if [ ! -x "$PREFIX/bin/terxo" ]; then'
        echo '  mkdir -p "$PREFIX/bin"'
        echo "  cat > \"\$PREFIX/bin/terxo\" <<'TERXO_EOF'"
        cat scripts/terxo
        echo 'TERXO_EOF'
        echo '  chmod +x "$PREFIX/bin/terxo"'
        echo '  for c in terxo-setup-storage terxo-info terxo-open terxo-reload-settings terxo-doctor terxo-backup terox terox-setup-storage terox-info terox-open terox-doctor terox-backup; do ln -sf terxo "$PREFIX/bin/$c"; done'
        echo 'fi'
        echo 'for c in terxo-setup-storage terxo-info terxo-open terxo-reload-settings terxo-doctor terxo-backup terox terox-setup-storage terox-info terox-open terox-doctor terox-backup; do ln -sf terxo "$PREFIX/bin/$c"; done'
        echo '[ -f "$HOME/.termux/termux.properties" ] || "$PREFIX/bin/terxo" setup >/dev/null 2>&1 || true'
    } >> "$BASHRC"
fi

echo "[*] Terxo branding applied"
