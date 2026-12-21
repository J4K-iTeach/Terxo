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
    [ -f "$f" ] && sed -i -E 's#https://((www\.)?cairographics\.org/releases|www\.x\.org/releases/individual/lib)/pixman-\$\{TERMUX_PKG_VERSION\}\.tar\.gz#https://deb.debian.org/debian/pool/main/p/pixman/pixman_${TERMUX_PKG_VERSION}.orig.tar.gz#' "$f"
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
sed -i -e 's|>Donate<|>Donate (Coming Soon)<|' -e 's|Termux:|Terxo:|g' -e 's|Add termux debug info|Add Terxo debug info|' "$RES/values/strings.xml"
# Theme matching logo: forest green primary
grep -q 'terxo_primary' "$RES/values/colors.xml" || sed -i 's|</resources>|    <color name="terxo_primary">#0B3D2E</color>\n    <color name="terxo_accent">#2EE66B</color>\n    <color name="terxo_primary_dark">#072A20</color>\n</resources>|' "$RES/values/colors.xml"
sed -i 's|@color/black|@color/terxo_primary|g' "$RES/values/themes.xml" 2>/dev/null || true
find "$APP" -path '*/res/values/themes.xml' -exec sed -i 's|@color/red_400|@color/terxo_primary|g; s|@color/red_800|@color/terxo_primary_dark|g' {} + 2>/dev/null || true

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

# Terxo apt repository (Batch 0): point apt at the Terxo flat repo hosted
# as assets of the fixed "repo" GitHub Release, never at official Termux
# (their debs are built for com.termux). Upstream wording verified
# 2026-12-21 in termux-packages packages/apt/build.sh:
#   echo "deb https://packages-cf.termux.dev/apt/termux-main/ stable main"
#   echo "# deb https://packages.termux.dev/apt/termux-main/ stable main"
# Unsigned for first test => [trusted=yes]. TODO(signing): generate Terxo
# GPG key, sign Release in CI, ship public key in termux-keyring, then
# drop trusted=yes. See REPO-PLAN.md section 4.
TERXO_REPO_URL="https://github.com/J4K-iTeach/Terxo/releases/download/repo/"
APT_BUILD="termux-packages-main/packages/apt/build.sh"
if [ -f "$APT_BUILD" ]; then
    sed -i -E "s|echo \"deb https://packages-cf\.termux\.dev/apt/termux-main/? stable main\"|echo \"deb [trusted=yes] ${TERXO_REPO_URL} ./\"|" "$APT_BUILD"
    sed -i -E "s|echo \"# deb https://packages\.termux\.dev/apt/termux-main/? stable main\"|echo \"# Terxo repository (flat repo on GitHub Releases)\"|" "$APT_BUILD"
    sed -i -E "s|echo \"# The main termux repository, with cloudflare cache\"|echo \"# The Terxo repository\"|" "$APT_BUILD"
    sed -i -E "s|echo \"# The main termux repository, without cloudflare cache\"|echo \"# Powered by J4K iTeach, Inc.\"|" "$APT_BUILD"
    if grep -q 'termux\.dev/apt' "$APT_BUILD"; then
        echo "[!] apt build.sh still points at official Termux repo; upstream wording changed, fix branding sed" >&2
        grep -n 'termux\.dev/apt' "$APT_BUILD" >&2
        exit 1
    fi
    grep -q 'releases/download/repo/' "$APT_BUILD" || { echo "[!] Terxo repo URL not written into apt build.sh" >&2; exit 1; }
fi
# root-repo/x11-repo debs would add official Termux sources if installed
# from the Terxo repo; neutralise their sources lines the same way.
for repo_pkg in root-repo x11-repo; do
    f="termux-packages-main/packages/$repo_pkg/build.sh"
    [ -f "$f" ] || continue
    sed -i -E "s@echo \"#? ?deb https://packages(-cf)?\.termux\.dev/apt/termux-(root|x11)/? [^\"]*\"@echo \"# Terxo: official Termux $repo_pkg is not available (built for com.termux)\"@" "$f"
    if grep -q 'termux\.dev/apt' "$f"; then
        echo "[!] $repo_pkg build.sh still points at official Termux repo" >&2
        exit 1
    fi
done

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
        echo 'for f in "$PREFIX"/bin/termux-*; do [ -e "$f" ] && mv -f "$f" "$PREFIX/bin/terxo-${f##*termux-}"; done'
        echo 'sed -i "s/termux-setup-package-manager/terxo-setup-package-manager/g" "$PREFIX"/lib/python*/debpython/files.py 2>/dev/null || true'
        echo 'sed -i "s/termux-setup-package-manager/terxo-setup-package-manager/g" "$PREFIX/bin/pkg" 2>/dev/null || true'
        echo 'export TERMUX_PKG_NO_MIRROR_SELECT=1 # Terxo: never rotate to official Termux mirrors'
        echo '[ -f "$HOME/.termux/termux.properties" ] || "$PREFIX/bin/terxo" setup >/dev/null 2>&1 || true'
    } >> "$BASHRC"
fi

echo "[*] Terxo branding applied"
# dash: git.kernel.org snapshot returned empty file in Build #11.
# Use upstream author site (verified sha256 for 0.5.13.6).
if grep -q '0.5.13.6' termux-packages-main/packages/dash/build.sh 2>/dev/null; then
  sed -i -E 's#https://git\.kernel\.org/pub/scm/utils/dash/dash\.git/snapshot/dash-\$\{TERMUX_PKG_VERSION\}\.tar\.gz#http://gondor.apana.org.au/~herbert/dash/files/dash-${TERMUX_PKG_VERSION}.tar.gz#' termux-packages-main/packages/dash/build.sh
  sed -i -E 's#^(TERMUX_PKG_SHA256=).*#\126aac476f476cef391c600cb064417d82a5465d8fc7c4fd56158c276e86538c1#' termux-packages-main/packages/dash/build.sh
fi
