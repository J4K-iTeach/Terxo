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

# Build #30 attempt 2 died building git: the GitLab-generated
# fontconfig-2.18.4.tar.gz archive no longer matches the checksum pinned
# in the termux-packages recipe (expected cecf4125..., got f10495c6...),
# not a Terxo code error. Use the official fontconfig release tar.xz
# from the same GitLab project instead; its sha256
# 95013637eff5f81d4871dd16cd098c273264c16d0f9f0b27cc43b81b2794bee3 is
# corroborated by FreeBSD ports and OpenEmbedded. Guarded per version so
# a future upstream version bump keeps its own URL/checksum.
# Build #38 (V1.0) died the same way after upstream bumped fontconfig to
# 2.19.0 (expected 9fe4b689..., got fd1e8b50...). Official 2.19.0
# release tar.xz sha256
# 726aa8ef573c08ae3a721ed537dea45070bd23f531b369a5b65034f4e3553227 was
# verified by downloading fontconfig-2.19.0.tar.xz (911004 bytes, top
# dir fontconfig-2.19.0/) and matches the OpenEmbedded upgrade patch.
FC_BUILD="termux-packages-main/packages/fontconfig/build.sh"
FC_SHA256=""
if [ -f "$FC_BUILD" ] && grep -q 'TERMUX_PKG_VERSION="2.18.4"' "$FC_BUILD"; then
    FC_SHA256="95013637eff5f81d4871dd16cd098c273264c16d0f9f0b27cc43b81b2794bee3"
elif [ -f "$FC_BUILD" ] && grep -q 'TERMUX_PKG_VERSION="2.19.0"' "$FC_BUILD"; then
    FC_SHA256="726aa8ef573c08ae3a721ed537dea45070bd23f531b369a5b65034f4e3553227"
fi
if [ -n "$FC_SHA256" ]; then
    sed -i -E 's#^TERMUX_PKG_SRCURL=.*#TERMUX_PKG_SRCURL="https://gitlab.freedesktop.org/api/v4/projects/890/packages/generic/fontconfig/$TERMUX_PKG_VERSION/fontconfig-$TERMUX_PKG_VERSION.tar.xz"#' "$FC_BUILD"
    sed -i -E "s#^TERMUX_PKG_SHA256=.*#TERMUX_PKG_SHA256=$FC_SHA256#" "$FC_BUILD"
    grep -q 'packages/generic/fontconfig' "$FC_BUILD" && grep -q "$FC_SHA256" "$FC_BUILD" || { echo "[!] fontconfig release-tarball fix did not apply"; exit 1; }
    echo "[*] fontconfig: official release tar.xz + pinned sha256"
fi

# Build #31 died building git the same way: the GitLab-generated
# cairo-1.18.6.tar.bz2 archive no longer matches the checksum pinned in
# the termux-packages recipe (expected 42b785e0..., got a95ae4f5...;
# Build #25 got yet another hash, 228ab300..., so the generated archive
# is unstable), not a Terxo code error. Use the official cairo release
# tar.xz instead, from the Debian pool (cairographics.org timed out in
# Builds #2/#3); its sha256
# 1c767308174337a74694da0f3ec069c271452163a1ef4540964c50c301f157d4 was
# verified by downloading cairo_1.18.6.orig.tar.xz (32725456 bytes,
# top dir cairo-1.18.6/) and matches the published upstream hash.
# Guarded to 1.18.6 so a future upstream version bump keeps its own
# URL/checksum.
CAIRO_BUILD="termux-packages-main/packages/libcairo/build.sh"
if [ -f "$CAIRO_BUILD" ] && grep -qE 'TERMUX_PKG_VERSION="?1\.18\.6"?' "$CAIRO_BUILD"; then
    sed -i -E 's#^TERMUX_PKG_SRCURL=.*#TERMUX_PKG_SRCURL="https://deb.debian.org/debian/pool/main/c/cairo/cairo_${TERMUX_PKG_VERSION}.orig.tar.xz"#' "$CAIRO_BUILD"
    sed -i -E 's#^TERMUX_PKG_SHA256=.*#TERMUX_PKG_SHA256=1c767308174337a74694da0f3ec069c271452163a1ef4540964c50c301f157d4#' "$CAIRO_BUILD"
    grep -q 'pool/main/c/cairo' "$CAIRO_BUILD" && grep -q '1c767308174337a74694da0f3ec069c271452163a1ef4540964c50c301f157d4' "$CAIRO_BUILD" || { echo "[!] libcairo release-tarball fix did not apply"; exit 1; }
    echo "[*] libcairo: official release tar.xz via Debian pool + pinned sha256"
fi

# Build #33 died the same way: the GitLab-generated
# xkeyboard-config-2.49 archive no longer matches the checksum pinned
# in the termux-packages recipe (expected deda99f7..., got dea89e6b...),
# not a Terxo code error. No official 2.49 release tarball exists yet
# (x.org/Debian latest is 2.48), so pin the recipe to 2.48 and use the
# official release tar.xz from the Debian pool; its sha256
# b77041324f0109f77161ee43743fe04baa485866af8460d31e476ad3f7648fd5 was
# verified by downloading xkeyboard-config_2.48.orig.tar.xz
# (953316 bytes, top dir xkeyboard-config-2.48/). Guarded to 2.49 so a
# future upstream version bump keeps its own URL/checksum.
for XKB_BUILD in termux-packages-main/packages/xkeyboard-config/build.sh termux-packages-main/x11-packages/xkeyboard-config/build.sh; do
    if [ -f "$XKB_BUILD" ] && grep -qE 'TERMUX_PKG_VERSION="?2\.49"?' "$XKB_BUILD"; then
        sed -i -E 's#^TERMUX_PKG_VERSION=.*#TERMUX_PKG_VERSION="2.48"#' "$XKB_BUILD"
        sed -i -E 's#^TERMUX_PKG_SRCURL=.*#TERMUX_PKG_SRCURL="https://deb.debian.org/debian/pool/main/x/xkeyboard-config/xkeyboard-config_${TERMUX_PKG_VERSION}.orig.tar.xz"#' "$XKB_BUILD"
        sed -i -E 's#^TERMUX_PKG_SHA256=.*#TERMUX_PKG_SHA256=b77041324f0109f77161ee43743fe04baa485866af8460d31e476ad3f7648fd5#' "$XKB_BUILD"
        grep -q 'pool/main/x/xkeyboard-config' "$XKB_BUILD" && grep -q 'b77041324f0109f77161ee43743fe04baa485866af8460d31e476ad3f7648fd5' "$XKB_BUILD" || { echo "[!] xkeyboard-config release-tarball fix did not apply"; exit 1; }
        echo "[*] xkeyboard-config: pinned 2.48 official release tar.xz via Debian pool + sha256"
    fi
done

# V1.0 Build #43 died building apt: doxygen 1.19.0 was tagged
# upstream 2026-12-29 and the GitHub-generated Release_1_19_0.tar.gz
# archive no longer matches the checksum pinned in the
# termux-packages recipe (expected fe9147d5..., got ee96512b...),
# not a Terxo code error. No official 1.19.0 src tarball asset
# exists yet (release has only generated archives; doxygen.nl is
# Cloudflare-challenged), and pinning 1.18.0 breaks upstream's
# 0001-disable-ipo.patch (context changed in 1.19.0), so update the
# pinned sha256 to the current archive hash instead. Verified by
# downloading Release_1_19_0.tar.gz independently (10169696 bytes,
# sha256 ee96512bf40caac55e7e98f68caa836d4a8b60fd91734287b2f6d12b4daf00a8,
# top dir doxygen-Release_1_19_0/, VERSION 1.19.0, ipo patch
# applies clean). Guarded to 1.19.0 + the stale hash so a future
# upstream recipe fix or version bump keeps its own checksum.
# Generated-archive hashes can drift again; if this recurs, pin an
# official release tarball once upstream publishes one.
DOXYGEN_BUILD="termux-packages-main/packages/doxygen/build.sh"
if [ -f "$DOXYGEN_BUILD" ] && grep -qE 'TERMUX_PKG_VERSION="?1\.19\.0"?' "$DOXYGEN_BUILD" && grep -q 'fe9147d5d423cf2433dc8e5190429b16fa97caecd381c285b622502fb54203b6' "$DOXYGEN_BUILD"; then
    sed -i -E 's#^TERMUX_PKG_SHA256=.*#TERMUX_PKG_SHA256=ee96512bf40caac55e7e98f68caa836d4a8b60fd91734287b2f6d12b4daf00a8#' "$DOXYGEN_BUILD"
    grep -q 'ee96512bf40caac55e7e98f68caa836d4a8b60fd91734287b2f6d12b4daf00a8' "$DOXYGEN_BUILD" || { echo "[!] doxygen checksum fix did not apply"; exit 1; }
    echo "[*] doxygen: updated 1.19.0 archive sha256"
fi

# V1.0 Build #44 attempts #1 and #2 both died building git/aarch64:
# archive.apache.org reset the apr-1.7.6.tar.bz2 download connection
# (curl 35, 0 bytes, every retry), not a Terxo code/checksum error.
# Point apr at Apache's dlcdn mirror instead; same official tarball
# (apr-1.7.6.tar.bz2 listed on dlcdn.apache.org/apr/), still
# checksum-verified by the package build itself. Guarded to the
# archive.apache.org URL so an upstream recipe change is untouched.
APR_BUILD="termux-packages-main/packages/apr/build.sh"
if [ -f "$APR_BUILD" ] && grep -q 'archive\.apache\.org/dist/apr/' "$APR_BUILD"; then
    sed -i 's#https://archive\.apache\.org/dist/apr/#https://dlcdn.apache.org/apr/#' "$APR_BUILD"
    grep -q 'dlcdn\.apache\.org/apr/' "$APR_BUILD" && ! grep -q 'archive\.apache\.org/dist/apr/' "$APR_BUILD" || { echo "[!] apr dlcdn mirror fix did not apply"; exit 1; }
    echo "[*] apr: download via dlcdn.apache.org mirror"
fi

# V1.0 Build #46 attempts #1 and #2 both died building apt/aarch64:
# archive.hadrons.org timed out connecting (curl 28, 0 bytes, every
# retry) downloading libmd-1.3.0.tar.xz, not a Terxo code/checksum
# error. Use the Debian pool orig tarball instead; verified by
# downloading libmd_1.3.0.orig.tar.xz (292952 bytes, top dir
# libmd-1.3.0/) whose sha256
# fc0f1eb6b6766470326f2c014693809190e67dba84274a6fbae9d4912d066706
# is identical to the checksum pinned in the termux-packages recipe
# (and OpenEmbedded), so only the URL changes. Guarded to 1.3.0 +
# the archive.hadrons.org URL so a future upstream recipe change or
# version bump keeps its own URL/checksum.
LIBMD_BUILD="termux-packages-main/packages/libmd/build.sh"
if [ -f "$LIBMD_BUILD" ] && grep -qE 'TERMUX_PKG_VERSION="?1\.3\.0"?' "$LIBMD_BUILD" && grep -q 'archive\.hadrons\.org/software/libmd/' "$LIBMD_BUILD"; then
    sed -i -E 's#^TERMUX_PKG_SRCURL=.*#TERMUX_PKG_SRCURL="https://deb.debian.org/debian/pool/main/libm/libmd/libmd_${TERMUX_PKG_VERSION}.orig.tar.xz"#' "$LIBMD_BUILD"
    grep -q 'pool/main/libm/libmd' "$LIBMD_BUILD" && grep -q 'fc0f1eb6b6766470326f2c014693809190e67dba84274a6fbae9d4912d066706' "$LIBMD_BUILD" && ! grep -q 'archive\.hadrons\.org' "$LIBMD_BUILD" || { echo "[!] libmd Debian pool mirror fix did not apply"; exit 1; }
    echo "[*] libmd: official 1.3.0 tarball via Debian pool, pinned sha256 unchanged"
fi

# Build #5 died on mirrors.kernel.org (gawk, while building apt).
# Point every GNU download at Berkeley OCF mirror (ftp.gnu.org timed out
# on gmp in Repository #6; OCF file checksum verified identical).
# nano-editor.org timed out in Repository #8; GNU mirror file checksum verified.
for f in termux-packages-main/packages/nano/build.sh; do
    [ -f "$f" ] && sed -i 's#https://nano-editor.org/dist/latest/#https://mirrors.ocf.berkeley.edu/gnu/nano/#' "$f"
done
grep -rlE '(mirrors\.kernel\.org|ftp\.gnu\.org)/gnu' termux-packages-main/packages/*/build.sh 2>/dev/null | \
    xargs -r sed -i -E 's#https://(mirrors\.kernel\.org|ftp\.gnu\.org)/gnu/#https://mirrors.ocf.berkeley.edu/gnu/#g'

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
sed -i -E 's|versionName "[^"]+"|versionName "1.0.0-beta"|' "$APP/app/build.gradle"
sed -i -e 's|>Donate<|>Donate (Coming Soon)<|' -e 's|Termux|Terxo|g' -e 's|Add termux debug info|Add Terxo debug info|' "$RES/values/strings.xml"
# Theme matching logo: forest green primary
grep -q 'terxo_primary' "$RES/values/colors.xml" || sed -i 's|</resources>|    <color name="terxo_primary">#0B3D2E</color>\n    <color name="terxo_accent">#2EE66B</color>\n    <color name="terxo_primary_dark">#072A20</color>\n</resources>|' "$RES/values/colors.xml"
sed -i 's|@color/black|@color/terxo_primary|g' "$RES/values/themes.xml" 2>/dev/null || true
find termux-apps-main -path '*/res/*/*.xml' -exec sed -i 's|@color/red_400|@color/terxo_primary|g; s|@color/red_800|@color/terxo_primary_dark|g; s|#F44336|#0B3D2E|g; s|#D32F2F|#072A20|g; s|name="red_400">#FF0000|name="red_400">#0B3D2E|g' {} + 2>/dev/null || true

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
        android:pathData="M325,349 h390 v94 h-390 z M468,443 h90 v253 h-90 z"/>
    <path android:fillColor="#2EE66B"
        android:pathData="M602,618 h113 v78 h-113 z"/>
</vector>
EOF

# Terxo menu icons (clean line style)
cat > "$RES/drawable/ic_terxo_doctor.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="960" android:viewportHeight="960"><group android:translateY="960"><path android:fillColor="#2EE66B" android:pathData="M420-440v60q0 17 11.5 28.5T460-340h40q17 0 28.5-11.5T540-380v-60h60q17 0 28.5-11.5T640-480v-40q0-17-11.5-28.5T600-560h-60v-60q0-17-11.5-28.5T500-660h-40q-17 0-28.5 11.5T420-620v60h-60q-17 0-28.5 11.5T320-520v40q0 17 11.5 28.5T360-440h60Zm47 355q-6-1-12-3-135-45-215-166.5T160-516v-189q0-25 14.5-45t37.5-29l240-90q14-5 28-5t28 5l240 90q23 9 37.5 29t14.5 45v189q0 140-80 261.5T505-88q-6 2-12 3t-13 1q-7 0-13-1Zm13-79q104-33 172-132t68-220v-189l-240-90-240 90v189q0 121 68 220t172 132Zm0-316Z"/></group></vector>
EOF
cat > "$RES/drawable/ic_terxo_update.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="960" android:viewportHeight="960"><group android:translateY="960"><path android:fillColor="#2EE66B" android:pathData="M280-40q-33 0-56.5-23.5T200-120v-720q0-33 23.5-56.5T280-920h400q33 0 56.5 23.5T760-840v124q18 7 29 22t11 34v80q0 19-11 34t-29 22v404q0 33-23.5 56.5T680-40H280Zm0-80h400v-720H280v720Zm0 0v-720 720Zm215-219.5q7-2.5 13-8.5l104-104q11-11 11.5-27.5T612-508q-11-11-27.5-11.5T556-509l-36 35v-126q0-17-11.5-28.5T480-640q-17 0-28.5 11.5T440-600v126l-36-35q-11-11-27.5-11T348-508q-11 11-11 28t11 28l104 104q6 6 13 8.5t15 2.5q8 0 15-2.5Z"/></group></vector>
EOF
cat > "$RES/drawable/ic_terxo_tools.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="960" android:viewportHeight="960"><group android:translateY="960"><path android:fillColor="#2EE66B" android:pathData="M360-360q-100 0-170-70t-70-170q0-20 3-40t11-38q5-10 12.5-15t16.5-7q9-2 18.5.5T199-689l105 105 72-72-105-105q-8-8-10.5-17.5T260-797q2-9 7-16.5t15-12.5q18-8 38-11t40-3q100 0 170 70t70 170q0 23-4 43.5T584-516l202 200q29 29 29 71t-29 71q-29 29-71 29t-71-30L444-376q-20 8-40.5 12t-43.5 4Zm0-80q26 0 52-8t47-25l243 243q5 5 13.5 4.5T729-231q5-5 5-13.5t-5-13.5L486-500q18-20 26-46.5t8-53.5q0-60-38.5-104.5T386-758l74 74q12 12 12 28t-12 28L332-500q-12 12-28 12t-28-12l-74-74q9 57 53.5 95.5T360-440Zm109-51Z"/></group></vector>
EOF
cat > "$RES/drawable/ic_terxo_backup.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="960" android:viewportHeight="960"><group android:translateY="960"><path android:fillColor="#2EE66B" android:pathData="m440-446-36 35q-11 11-27.5 11T348-412q-11-11-11-28t11-28l104-104q12-12 28-12t28 12l104 104q11 11 11.5 27.5T612-412q-11 11-27.5 11.5T556-411l-36-35v206h220q42 0 71-29t29-71q0-42-29-71t-71-29h-60v-80q0-83-58.5-141.5T480-720q-83 0-141.5 58.5T280-520h-20q-58 0-99 41t-41 99q0 58 41 99t99 41h60q17 0 28.5 11.5T360-200q0 17-11.5 28.5T320-160h-60q-91 0-155.5-63T40-377q0-78 47-139t123-78q25-92 100-149t170-57q117 0 198.5 81.5T760-520q69 8 114.5 59.5T920-340q0 75-52.5 127.5T740-160H520q-33 0-56.5-23.5T440-240v-206Zm40 6Z"/></group></vector>
EOF
cat > "$RES/drawable/ic_terxo_network.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="960" android:viewportHeight="960"><group android:translateY="960"><path android:fillColor="#2EE66B" android:pathData="M325-111.5q-73-31.5-127.5-86t-86-127.5Q80-398 80-480.5t31.5-155q31.5-72.5 86-127t127.5-86Q398-880 480.5-880t155 31.5q72.5 31.5 127 86t86 127Q880-563 880-480.5T848.5-325q-31.5 73-86 127.5t-127 86Q563-80 480.5-80T325-111.5ZM480-162q26-36 45-75t31-83H404q12 44 31 83t45 75Zm-104-16q-18-33-31.5-68.5T322-320H204q29 50 72.5 87t99.5 55Zm208 0q56-18 99.5-55t72.5-87H638q-9 38-22.5 73.5T584-178ZM170-400h136q-3-20-4.5-39.5T300-480q0-21 1.5-40.5T306-560H170q-5 20-7.5 39.5T160-480q0 21 2.5 40.5T170-400Zm216 0h188q3-20 4.5-39.5T580-480q0-21-1.5-40.5T574-560H386q-3 20-4.5 39.5T380-480q0 21 1.5 40.5T386-400Zm268 0h136q5-20 7.5-39.5T800-480q0-21-2.5-40.5T790-560H654q3 20 4.5 39.5T660-480q0 21-1.5 40.5T654-400Zm-16-240h118q-29-50-72.5-87T584-782q18 33 31.5 68.5T638-640Zm-234 0h152q-12-44-31-83t-45-75q-26 36-45 75t-31 83Zm-200 0h118q9-38 22.5-73.5T376-782q-56 18-99.5 55T204-640Z"/></group></vector>
EOF
cat > "$RES/drawable/ic_terxo_clear.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="960" android:viewportHeight="960"><group android:translateY="960"><path android:fillColor="#2EE66B" android:pathData="M200-200q-33 0-56.5-23.5T120-280v-360q-17 0-28.5-11.5T80-680q0-17 11.5-28.5T120-720h120v-20q0-17 11.5-28.5T280-780h80q17 0 28.5 11.5T400-740v20h120q17 0 28.5 11.5T560-680q0 17-11.5 28.5T520-640v360q0 33-23.5 56.5T440-200H200Zm440-40q-17 0-28.5-11.5T600-280q0-17 11.5-28.5T640-320h80q17 0 28.5 11.5T760-280q0 17-11.5 28.5T720-240h-80Zm0-160q-17 0-28.5-11.5T600-440q0-17 11.5-28.5T640-480h160q17 0 28.5 11.5T840-440q0 17-11.5 28.5T800-400H640Zm0-160q-17 0-28.5-11.5T600-600q0-17 11.5-28.5T640-640h200q17 0 28.5 11.5T880-600q0 17-11.5 28.5T840-560H640Zm-440-80v360h240v-360H200Z"/></group></vector>
EOF
cat > "$RES/drawable/ic_terxo_history.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="960" android:viewportHeight="960"><group android:translateY="960"><path android:fillColor="#2EE66B" android:pathData="M480-120q-126 0-223-76.5T131-392q-4-15 6-27.5t27-14.5q16-2 29 6t18 24q24 90 99 147t170 57q117 0 198.5-81.5T760-480q0-117-81.5-198.5T480-760q-69 0-129 32t-101 88h70q17 0 28.5 11.5T360-600q0 17-11.5 28.5T320-560H160q-17 0-28.5-11.5T120-600v-160q0-17 11.5-28.5T160-800q17 0 28.5 11.5T200-760v54q51-64 124.5-99T480-840q75 0 140.5 28.5t114 77q48.5 48.5 77 114T840-480q0 75-28.5 140.5t-77 114q-48.5 48.5-114 77T480-120Zm40-376 100 100q11 11 11 28t-11 28q-11 11-28 11t-28-11L452-452q-6-6-9-13.5t-3-15.5v-159q0-17 11.5-28.5T480-680q17 0 28.5 11.5T520-640v144Z"/></group></vector>
EOF
cat > "$RES/drawable/ic_terxo_folder.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="960" android:viewportHeight="960"><group android:translateY="960"><path android:fillColor="#2EE66B" android:pathData="M160-160q-33 0-56.5-23.5T80-240v-480q0-33 23.5-56.5T160-800h207q16 0 30.5 6t25.5 17l57 57h320q33 0 56.5 23.5T880-640v400q0 33-23.5 56.5T800-160H160Zm0-80h640v-400H447l-80-80H160v480Zm0 0v-480 480Z"/></group></vector>
EOF
cat > "$RES/drawable/ic_terxo_python.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="960" android:viewportHeight="960"><group android:translateY="960"><path android:fillColor="#2EE66B" android:pathData="m193-479 155 155q11 11 11 28t-11 28q-11 11-28 11t-28-11L108-452q-6-6-8.5-13T97-480q0-8 2.5-15t8.5-13l184-184q12-12 28.5-12t28.5 12q12 12 12 28.5T349-635L193-479Zm574-2L612-636q-11-11-11-28t11-28q11-11 28-11t28 11l184 184q6 6 8.5 13t2.5 15q0 8-2.5 15t-8.5 13L668-268q-12 12-28 11.5T612-269q-12-12-12-28.5t12-28.5l155-155Z"/></group></vector>
EOF
cat > "$RES/drawable/ic_terxo_bot.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="960" android:viewportHeight="960"><group android:translateY="960"><path android:fillColor="#2EE66B" android:pathData="M160-360q-50 0-85-35t-35-85q0-50 35-85t85-35v-80q0-33 23.5-56.5T240-760h120q0-50 35-85t85-35q50 0 85 35t35 85h120q33 0 56.5 23.5T800-680v80q50 0 85 35t35 85q0 50-35 85t-85 35v160q0 33-23.5 56.5T720-120H240q-33 0-56.5-23.5T160-200v-160Zm242.5-97.5Q420-475 420-500t-17.5-42.5Q385-560 360-560t-42.5 17.5Q300-525 300-500t17.5 42.5Q335-440 360-440t42.5-17.5Zm240 0Q660-475 660-500t-17.5-42.5Q625-560 600-560t-42.5 17.5Q540-525 540-500t17.5 42.5Q575-440 600-440t42.5-17.5ZM360-280h240q17 0 28.5-11.5T640-320q0-17-11.5-28.5T600-360H360q-17 0-28.5 11.5T320-320q0 17 11.5 28.5T360-280Zm-120 80h480v-480H240v480Zm240-240Z"/></group></vector>
EOF
cat > "$RES/drawable/ic_terxo_mytools.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="960" android:viewportHeight="960"><group android:translateY="960"><path android:fillColor="#2EE66B" android:pathData="M183.5-183.5Q160-207 160-240t23.5-56.5Q207-320 240-320t56.5 23.5Q320-273 320-240t-23.5 56.5Q273-160 240-160t-56.5-23.5Zm240 0Q400-207 400-240t23.5-56.5Q447-320 480-320t56.5 23.5Q560-273 560-240t-23.5 56.5Q513-160 480-160t-56.5-23.5Zm240 0Q640-207 640-240t23.5-56.5Q687-320 720-320t56.5 23.5Q800-273 800-240t-23.5 56.5Q753-160 720-160t-56.5-23.5Zm-480-240Q160-447 160-480t23.5-56.5Q207-560 240-560t56.5 23.5Q320-513 320-480t-23.5 56.5Q273-400 240-400t-56.5-23.5Zm240 0Q400-447 400-480t23.5-56.5Q447-560 480-560t56.5 23.5Q560-513 560-480t-23.5 56.5Q513-400 480-400t-56.5-23.5Zm240 0Q640-447 640-480t23.5-56.5Q687-560 720-560t56.5 23.5Q800-513 800-480t-23.5 56.5Q753-400 720-400t-56.5-23.5Zm-480-240Q160-687 160-720t23.5-56.5Q207-800 240-800t56.5 23.5Q320-753 320-720t-23.5 56.5Q273-640 240-640t-56.5-23.5Zm240 0Q400-687 400-720t23.5-56.5Q447-800 480-800t56.5 23.5Q560-753 560-720t-23.5 56.5Q513-640 480-640t-56.5-23.5Zm240 0Q640-687 640-720t23.5-56.5Q687-800 720-800t56.5 23.5Q800-753 800-720t-23.5 56.5Q753-640 720-640t-56.5-23.5Z"/></group></vector>
EOF

# Settings: About Terxo + copyright, no Termux author
sed -i 's|>About<|>About Terxo<|' "$RES/values/strings.xml"
PREFS=$(find termux-apps-main -name root_preferences.xml | head -1)
if [ -n "$PREFS" ]; then
  sed -i 's|app:title="@string/about_preference_title"|app:title="@string/about_preference_title" app:summary="Terxo V1.0 (BETA) © 2026 J4K iTeach All rights reserved."|' "$PREFS"
fi

# Settings UI: Material icons + summaries (Material 3 style)
cat > "$RES/drawable/ic_terxo_settings.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="960" android:viewportHeight="960"><group android:translateY="960"><path android:fillColor="#2EE66B" android:pathData="M433-80q-27 0-46.5-18T363-142l-9-66q-13-5-24.5-12T307-235l-62 26q-25 11-50 2t-39-32l-47-82q-14-23-8-49t27-43l53-40q-1-7-1-13.5v-27q0-6.5 1-13.5l-53-40q-21-17-27-43t8-49l47-82q14-23 39-32t50 2l62 26q11-8 23-15t24-12l9-66q4-26 23.5-44t46.5-18h94q27 0 46.5 18t23.5 44l9 66q13 5 24.5 12t22.5 15l62-26q25-11 50-2t39 32l47 82q14 23 8 49t-27 43l-53 40q1 7 1 13.5v27q0 6.5-2 13.5l53 40q21 17 27 43t-8 49l-48 82q-14 23-39 32t-50-2l-60-26q-11 8-23 15t-24 12l-9 66q-4 26-23.5 44T527-80h-94Zm7-80h79l14-106q31-8 57.5-23.5T639-327l99 41 39-68-86-65q5-14 7-29.5t2-31.5q0-16-2-31.5t-7-29.5l86-65-39-68-99 42q-22-23-48.5-38.5T533-694l-13-106h-79l-14 106q-31 8-57.5 23.5T321-633l-99-41-39 68 86 64q-5 15-7 30t-2 32q0 16 2 31t7 30l-86 65 39 68 99-42q22 23 48.5 38.5T427-266l13 106Zm42-180q58 0 99-41t41-99q0-58-41-99t-99-41q-59 0-99.5 41T342-480q0 58 40.5 99t99.5 41Zm-2-140Z"/></group></vector>
EOF
cat > "$RES/drawable/ic_terxo_info.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="960" android:viewportHeight="960"><group android:translateY="960"><path android:fillColor="#2EE66B" android:pathData="M508.5-291.5Q520-303 520-320v-160q0-17-11.5-28.5T480-520q-17 0-28.5 11.5T440-480v160q0 17 11.5 28.5T480-280q17 0 28.5-11.5Zm0-320Q520-623 520-640t-11.5-28.5Q497-680 480-680t-28.5 11.5Q440-657 440-640t11.5 28.5Q463-600 480-600t28.5-11.5ZM480-80q-83 0-156-31.5T197-197q-54-54-85.5-127T80-480q0-83 31.5-156T197-763q54-54 127-85.5T480-880q83 0 156 31.5T763-763q54 54 85.5 127T880-480q0 83-31.5 156T763-197q-54 54-127 85.5T480-80Zm0-80q134 0 227-93t93-227q0-134-93-227t-227-93q-134 0-227 93t-93 227q0 134 93 227t227 93Zm0-320Z"/></group></vector>
EOF
cat > "$RES/drawable/ic_terxo_donate.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="960" android:viewportHeight="960"><group android:translateY="960"><path android:fillColor="#2EE66B" android:pathData="M451.5-152q-14.5-5-25.5-16l-69-63q-106-97-191.5-192.5T80-634q0-94 63-157t157-63q53 0 100 22.5t80 61.5q33-39 80-61.5T660-854q94 0 157 63t63 157q0 115-85 211T602-230l-68 62q-11 11-25.5 16t-28.5 5q-14 0-28.5-5ZM442-690q-29-41-62-62.5T300-774q-60 0-100 40t-40 100q0 52 37 110.5T285.5-410q51.5 55 106 103t88.5 79q34-31 88.5-79t106-103Q726-465 763-523.5T800-634q0-60-40-100t-100-40q-47 0-80 21.5T518-690q-7 10-17 15t-21 5q-11 0-21-5t-17-15Zm38 189Z"/></group></vector>
EOF
if [ -n "$PREFS" ]; then
  sed -i 's|app:key="termux"|app:key="termux" app:icon="@drawable/ic_terxo_settings"|' "$PREFS"
  sed -i 's|app:key="about"|app:key="about" app:icon="@drawable/ic_terxo_info"|' "$PREFS"
  sed -i 's|app:key="donate"|app:key="donate" app:icon="@drawable/ic_terxo_donate" app:summary="Coming soon"|' "$PREFS"
  sed -i '/app:key="donate"/,/app:isPreferenceVisible="false"/s|app:isPreferenceVisible="false"|app:isPreferenceVisible="true"|' "$PREFS"
fi

# Donate (Coming Soon): upstream hides it for unknown signing keys and
# opens the Termux donate page on tap. Force visible, tap shows Coming soon.
SETTINGS_JAVA=$(find termux-apps-main -name SettingsActivity.java | head -1)
if [ -n "$SETTINGS_JAVA" ] && ! grep -q 'Terxo donate coming soon' "$SETTINGS_JAVA"; then
python3 - "$SETTINGS_JAVA" <<'PYEOF2'
import pathlib, sys
p=pathlib.Path(sys.argv[1]); t=p.read_text()
t=t.replace('import android.os.Environment;', 'import android.os.Environment;\nimport android.widget.Toast;', 1)
t=t.replace('donatePreference.setVisible(false);', 'donatePreference.setVisible(true); // Terxo donate coming soon')
t=t.replace('ShareUtils.openUrl(context, TermuxConstants.TERMUX_DONATE_URL);',
            'Toast.makeText(context, "Donate (Coming Soon)", Toast.LENGTH_SHORT).show();')
print('[*] Donate patch:', 'Terxo donate coming soon' in t, 'TERMUX_DONATE_URL' not in t)
p.write_text(t)
PYEOF2
fi


# About: Terxo only - no Termux GitHub/email/Reddit/Wiki/plugin links
SETTINGS2=$(find termux-apps-main -name SettingsActivity.java | head -1)
if [ -n "$SETTINGS2" ]; then
python3 - "$SETTINGS2" <<'PYEOF4'
import pathlib,sys,re
p=pathlib.Path(sys.argv[1]); t=p.read_text()
custom='aboutString.append("# Terxo V1.0 (BETA)" + "\\n\\n" + "Powered by J4K iTeach" + "\\n\\n## Links\\n\\n[Terxo on GitHub](https://github.com/J4K-iTeach/Terxo)\\n[Terxo Releases](https://github.com/J4K-iTeach/Terxo/releases)\\n");'
t=re.sub(r'aboutString\.append\(TermuxUtils\.getAppInfoMarkdownString[^;]+;',lambda m:custom,t)
t=re.sub(r'aboutString\.append\("\\n\\n"\)\.append\(TermuxUtils\.getImportantLinksMarkdownString\(context\)\);','',t)
print('[*] About Terxo-only:', 'Terxo on GitHub' in t, 'getImportantLinks' not in t)
p.write_text(t)
PYEOF4
fi

# Drawer: My Tools + Terxo Tools at bottom, outside tools folder
# NOTE: no app:insetTop/insetBottom on MaterialButton - material 1.4.0 lacks them (build #24 resource-link failure)
for LAYOUT in $(find termux-apps-main -name activity_termux.xml); do
python3 - "$LAYOUT" <<'PYEOF'
import sys, pathlib
p=pathlib.Path(sys.argv[1]); t=p.read_text()
import re
m=re.search(r'<LinearLayout\s+style="\?android:attr/buttonBarStyle"', t)
if not m:
    print("[!] Drawer button bar not found, skipping drawer buttons"); sys.exit(0)
anchor=m.group(0)
btn_lines=[
'<LinearLayout',
'                    android:layout_width="match_parent"',
'                    android:layout_height="wrap_content"',
'                    android:orientation="horizontal">',
'                    <com.google.android.material.button.MaterialButton',
'                        android:id="@+id/my_tools_button"',
'                        style="?android:attr/buttonBarButtonStyle"',
'                        android:layout_width="0dp"',
'                        android:layout_height="44dp"',
'                        android:layout_weight="1"',
'                        android:layout_margin="4dp"',
'                        android:textColor="#F5F4F0"',
'                        android:textSize="13sp"',
'                        app:backgroundTint="#2A2A28"',
'                        app:cornerRadius="12dp"',
'                        android:text="My Tools" />',
'                    <com.google.android.material.button.MaterialButton',
'                        android:id="@+id/terxo_tools_button"',
'                        style="?android:attr/buttonBarButtonStyle"',
'                        android:layout_width="0dp"',
'                        android:layout_height="44dp"',
'                        android:layout_weight="1"',
'                        android:layout_margin="4dp"',
'                        android:textColor="#2EE66B"',
'                        android:textSize="13sp"',
'                        app:backgroundTint="#2A2A28"',
'                        app:cornerRadius="12dp"',
'                        android:text="Terxo Tools" />',
'                </LinearLayout>',
'',
'                ']
buttons="\n".join(btn_lines)
t=t.replace(anchor, buttons+anchor,1)
p.write_text(t); print("[*] Drawer buttons added")
PYEOF
done
ACTIVITY2=$(find termux-apps-main -name TermuxActivity.java | head -1)
if [ -n "$ACTIVITY2" ] && grep -rq 'my_tools_button' termux-apps-main --include=activity_termux.xml; then
python3 - "$ACTIVITY2" <<'PYEOF'
import sys, pathlib
p=pathlib.Path(sys.argv[1]); t=p.read_text()
anchor="settingsButton.setOnClickListener(v -> {"
assert anchor in t
lines=[
'findViewById(R.id.my_tools_button).setOnClickListener(v -> {',
'            TerminalSession session = getCurrentSession();',
'            if (session != null) session.write("terxo mytools\\r");',
'            getDrawer().closeDrawers();',
'        });',
'        findViewById(R.id.terxo_tools_button).setOnClickListener(v -> {',
'            TerminalSession session = getCurrentSession();',
'            if (session != null) session.write("terxo tools\\r");',
'            getDrawer().closeDrawers();',
'        });',
'        ']
t=t.replace(anchor, "\n".join(lines)+anchor,1)
p.write_text(t); print("[*] Drawer listeners added")
PYEOF
fi

# Terxo 3-dots menu tools
ACTIVITY=$(find termux-apps-main -name TermuxActivity.java | head -1)
if [ -n "$ACTIVITY" ]; then
python3 - "$ACTIVITY" <<'PYEOF'
import sys, pathlib
p = pathlib.Path(sys.argv[1]); t = p.read_text()
def rep(a, b):
    global t
    assert a in t, a[:80]
    t = t.replace(a, b, 1)
rep("private static final int CONTEXT_MENU_REPORT_ID = 9;",
    "private static final int CONTEXT_MENU_REPORT_ID = 9;\n    private static final int CONTEXT_MENU_TERXO_DOCTOR_ID = 20;\n    private static final int CONTEXT_MENU_TERXO_UPDATE_ID = 21;\n    private static final int CONTEXT_MENU_TERXO_TOOLS_ID = 22;\n    private static final int CONTEXT_MENU_TERXO_BACKUP_ID = 23;\n    private static final int CONTEXT_MENU_TERXO_CLEAR_ID = 24;\n    private static final int CONTEXT_MENU_TERXO_NET_ID = 25;\n    private static final int CONTEXT_MENU_TERXO_HISTORY_ID = 26;\n    private static final int CONTEXT_MENU_TERXO_FOLDER_ID = 27;\n    private static final int CONTEXT_MENU_TERXO_PYTHON_ID = 28;\n    private static final int CONTEXT_MENU_TERXO_BOT_ID = 29;\n    private static final int CONTEXT_MENU_TERXO_MYTOOLS_ID = 30;\n    private static final int CONTEXT_MENU_TERXO_ADDTOOL_ID = 31;")
rep("menu.add(Menu.NONE, CONTEXT_MENU_REPORT_ID, Menu.NONE, R.string.action_report_issue);",
    "android.view.SubMenu terxoTools = menu.addSubMenu(\"Terxo Tools\");\n        terxoTools.add(Menu.NONE, CONTEXT_MENU_TERXO_DOCTOR_ID, Menu.NONE, \"Terxo Doctor\").setIcon(R.drawable.ic_terxo_doctor);\n        terxoTools.add(Menu.NONE, CONTEXT_MENU_TERXO_UPDATE_ID, Menu.NONE, \"Update Packages\").setIcon(R.drawable.ic_terxo_update);\n        terxoTools.add(Menu.NONE, CONTEXT_MENU_TERXO_TOOLS_ID, Menu.NONE, \"Installed Tools\").setIcon(R.drawable.ic_terxo_tools);\n        terxoTools.add(Menu.NONE, CONTEXT_MENU_TERXO_BACKUP_ID, Menu.NONE, \"Backup Home\").setIcon(R.drawable.ic_terxo_backup);\n        terxoTools.add(Menu.NONE, CONTEXT_MENU_TERXO_NET_ID, Menu.NONE, \"Network Test\").setIcon(R.drawable.ic_terxo_network);\n        terxoTools.add(Menu.NONE, CONTEXT_MENU_TERXO_CLEAR_ID, Menu.NONE, \"Clear Screen\").setIcon(R.drawable.ic_terxo_clear);\n        terxoTools.add(Menu.NONE, CONTEXT_MENU_TERXO_HISTORY_ID, Menu.NONE, \"Command History\").setIcon(R.drawable.ic_terxo_history);\n        terxoTools.add(Menu.NONE, CONTEXT_MENU_TERXO_FOLDER_ID, Menu.NONE, \"Home Folder\").setIcon(R.drawable.ic_terxo_folder);\n        terxoTools.add(Menu.NONE, CONTEXT_MENU_TERXO_PYTHON_ID, Menu.NONE, \"Python Shell\").setIcon(R.drawable.ic_terxo_python);\n        terxoTools.add(Menu.NONE, CONTEXT_MENU_TERXO_BOT_ID, Menu.NONE, \"New Bot Project\").setIcon(R.drawable.ic_terxo_bot);\n        terxoTools.add(Menu.NONE, CONTEXT_MENU_TERXO_MYTOOLS_ID, Menu.NONE, \"My Tools (.py)\").setIcon(R.drawable.ic_terxo_mytools);\n        terxoTools.add(Menu.NONE, CONTEXT_MENU_TERXO_ADDTOOL_ID, Menu.NONE, \"Add .py Tool\").setIcon(R.drawable.ic_terxo_mytools);\n        menu.add(Menu.NONE, CONTEXT_MENU_REPORT_ID, Menu.NONE, R.string.action_report_issue);")
rep("case CONTEXT_MENU_REPORT_ID:",
    "case CONTEXT_MENU_TERXO_DOCTOR_ID:\n                if (session != null) session.write(\"terxo doctor\\r\");\n                return true;\n            case CONTEXT_MENU_TERXO_UPDATE_ID:\n                if (session != null) session.write(\"pkg update && pkg upgrade -y\\r\");\n                return true;\n            case CONTEXT_MENU_TERXO_TOOLS_ID:\n                if (session != null) session.write(\"terxo tools\\r\");\n                return true;\n            case CONTEXT_MENU_TERXO_BACKUP_ID:\n                if (session != null) session.write(\"terxo backup\\r\");\n                return true;\n            case CONTEXT_MENU_TERXO_NET_ID:\n                if (session != null) session.write(\"terxo net\\r\");\n                return true;\n            case CONTEXT_MENU_TERXO_CLEAR_ID:\n                if (session != null) session.write(\"clear\\r\");\n                return true;\n            case CONTEXT_MENU_TERXO_HISTORY_ID:\n                if (session != null) session.write(\"history\\r\");\n                return true;\n            case CONTEXT_MENU_TERXO_FOLDER_ID:\n                if (session != null) session.write(\"cd ~ && ls -la\\r\");\n                return true;\n            case CONTEXT_MENU_TERXO_PYTHON_ID:\n                if (session != null) session.write(\"python3\\r\");\n                return true;\n            case CONTEXT_MENU_TERXO_BOT_ID:\n                if (session != null) session.write(\"terxo bot mybot\\r\");\n                return true;\n            case CONTEXT_MENU_TERXO_MYTOOLS_ID:\n                if (session != null) session.write(\"terxo mytools\\r\");\n                return true;\n            case CONTEXT_MENU_TERXO_ADDTOOL_ID:\n                if (session != null) session.write(\"ls ~/storage/downloads/*.py 2>/dev/null; echo Add: terxo mytools add ~/storage/downloads/FILE.py\\r\");\n                return true;\n            case CONTEXT_MENU_REPORT_ID:")
p.write_text(t)
print("[*] Terxo menu tools added")
PYEOF
fi

# Notification icon: Bold T Cursor silhouette (was Termux >_ prompt)
cat > "$RES/drawable/ic_service_notification.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp"
    android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="#FFFFFF"
        android:pathData="M3,4.5 h18 v4.2 h-18 z M10,8.7 h4 v11.3 h-4 z"/>
    <path android:fillColor="#FFFFFF"
        android:pathData="M15.5,16.2 h5.5 v3.8 h-5.5 z"/>
</vector>
EOF

# Notification title + color: "Terxo" on forest green (was package name on blue-gray)
find "$APP" -name 'TermuxConstants.java' -exec sed -i -E 's|(TERMUX_APP_NAME = )"[^"]+"|\1"Terxo"|' {} + 2>/dev/null || true
sed -i -E 's|(manifestPlaceholders\.TERMUX_APP_NAME = )"[^"]+"|\1"Terxo"|' "$APP/app/build.gradle" 2>/dev/null || true
find "$APP" -name 'TermuxService.java' -exec sed -i 's|builder.setColor(0xFF607D8B)|builder.setColor(0xFF0B3D2E)|' {} + 2>/dev/null || true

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
    sed -i -E "s|echo \"# The main termux repository, without cloudflare cache\"|echo \"# Powered by J4K iTeach\"|" "$APT_BUILD"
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
if ! grep -q 'Terxo V0.3 helper' "$BASHRC"; then
    {
        echo ''
        echo '# Terxo V0.3 helper: install/update the terxo command'
        echo 'if ! grep -q "1.0.0-beta" "$PREFIX/bin/terxo" 2>/dev/null; then'
        echo '  mkdir -p "$PREFIX/bin"'
        echo "  cat > \"\$PREFIX/bin/terxo\" <<'TERXO_EOF'"
        cat scripts/terxo
        echo 'TERXO_EOF'
        echo '  chmod +x "$PREFIX/bin/terxo"'
        echo '  for c in terxo-setup-storage terxo-info terxo-open terxo-reload-settings terxo-doctor terxo-backup terxo-api terxo-py terxo-serve terxo-net terxo-bot terxo-new terxo-dl terxo-share terxo-qr terox terox-setup-storage terox-info terox-open terox-doctor terox-backup; do ln -sf terxo "$PREFIX/bin/$c"; done'
        echo 'fi'
        echo 'for c in terxo-setup-storage terxo-info terxo-open terxo-reload-settings terxo-doctor terxo-backup terxo-api terxo-py terxo-serve terxo-net terxo-bot terxo-new terxo-dl terxo-share terxo-qr terox terox-setup-storage terox-info terox-open terox-doctor terox-backup; do ln -sf terxo "$PREFIX/bin/$c"; done'
        echo 'for f in "$PREFIX"/bin/termux-*; do [ -e "$f" ] && mv -f "$f" "$PREFIX/bin/terxo-${f##*termux-}"; done'
        echo 'sed -i "s/termux-setup-package-manager/terxo-setup-package-manager/g" "$PREFIX"/lib/python*/debpython/files.py 2>/dev/null || true'
        echo 'sed -i "s/termux-setup-package-manager/terxo-setup-package-manager/g" "$PREFIX/bin/pkg" 2>/dev/null || true'
        echo 'export TERMUX_PKG_NO_MIRROR_SELECT=1 # Terxo: never rotate to official Termux mirrors'
        echo 'grep -q "Terxo V1.0" "$HOME/.termux/termux.properties" 2>/dev/null || { "$PREFIX/bin/terxo" setup >/dev/null 2>&1; "$PREFIX/bin/terxo" reload-settings >/dev/null 2>&1; } || true'
    } >> "$BASHRC"
fi

cat >> "$BASHRC" <<'TERXO_CLI_EOF'

# Terxo V0.3 advanced CLI
export HISTCONTROL=ignoreboth
export HISTSIZE=5000
export HISTFILESIZE=10000
shopt -s histappend checkwinsize 2>/dev/null
PS1='\[\e[1;32m\]terxo\[\e[0m\]:\[\e[1;36m\]\w\[\e[0m\]$ '
alias ls='ls --color=auto'
alias grep='grep --color=auto'
command_not_found_handle() {
    _cmd="$1"; shift
    case "$_cmd" in
        termux-*) _alt="terxo-${_cmd#termux-}" ;;
        terox-*) _alt="terxo-${_cmd#terox-}" ;;
        *) _alt="" ;;
    esac
    if [ -n "$_alt" ] && command -v "$_alt" >/dev/null 2>&1; then
        echo "Terxo: $_cmd -> $_alt"
        "$_alt" "$@"
        return $?
    fi
    echo "No command $_cmd found in Terxo." >&2
    echo "Try: pkg install $_cmd   or   terxo help" >&2
    return 127
}
# pkg wrapper: termux-* package names auto-become terxo-*
pkg() {
    _args=""
    for _a in "$@"; do
        case "$_a" in termux-*) _a="terxo-${_a#termux-}" ;; esac
        _args="$_args $_a"
    done
    # shellcheck disable=SC2086
    command pkg $_args
}
# First open: clear bootstrap install logs, show clean welcome
if [ ! -f "$HOME/.terxo-first-open-done" ]; then
    printf '\033[H\033[2J\033[3J'
    [ -f "$PREFIX/etc/motd" ] && cat "$PREFIX/etc/motd"
    touch "$HOME/.terxo-first-open-done"
fi
TERXO_CLI_EOF

echo "[*] Terxo branding applied"
# dash: git.kernel.org snapshot returned empty file in Build #11.
# Use upstream author site (verified sha256 for 0.5.13.6).
if grep -q '0.5.13.6' termux-packages-main/packages/dash/build.sh 2>/dev/null; then
  sed -i -E 's#https://git\.kernel\.org/pub/scm/utils/dash/dash\.git/snapshot/dash-\$\{TERMUX_PKG_VERSION\}\.tar\.gz#http://gondor.apana.org.au/~herbert/dash/files/dash-${TERMUX_PKG_VERSION}.tar.gz#' termux-packages-main/packages/dash/build.sh
  sed -i -E 's#^(TERMUX_PKG_SHA256=).*#\126aac476f476cef391c600cb064417d82a5465d8fc7c4fd56158c276e86538c1#' termux-packages-main/packages/dash/build.sh
fi

# Terxo V0.3: theme + 2-row extra keys as app defaults (reflect on first
# open, no exit/restart needed), compact drawer buttons, toolbar color.
COLORSCHEME=$(find termux-apps-main -name TerminalColorScheme.java | head -1)
if [ -n "$COLORSCHEME" ]; then
  sed -i 's|0xffffffff, 0xff000000, 0xffffffff};|0xfff5f4f0, 0xff0b3d2e, 0xff2ee66b};|' "$COLORSCHEME"
  echo "[*] Default terminal colors set"
fi
PROPCONST=$(find termux-apps-main -name TermuxPropertyConstants.java | head -1)
if [ -n "$PROPCONST" ]; then
python3 - "$PROPCONST" <<'PYEOF3'
import pathlib,sys,re
p=pathlib.Path(sys.argv[1]); t=p.read_text()
new="public static final String DEFAULT_IVALUE_EXTRA_KEYS = \"[['ESC','CTRL','ALT','TAB','|','~','^',{key:'UP',display:'\u2191'},'KEYBOARD']]\"; // Terxo mockup row"
t2=re.sub(r'public static final String DEFAULT_IVALUE_EXTRA_KEYS = .*?// Double row',lambda m:new,t,count=1)
print('[*] Default extra keys 2-row:', t2!=t)
p.write_text(t2)
PYEOF3
fi
for LAYOUT in $(find termux-apps-main -name activity_termux.xml); do
python3 - "$LAYOUT" <<'PYEOF3'
import pathlib,sys,re
p=pathlib.Path(sys.argv[1]); t=p.read_text()
t=t.replace('android:background="@color/black"','android:background="#0B3D2E"')
t=re.sub(r'(style="\?android:attr/buttonBarStyle"[^>]*android:orientation=")vertical(")',r'\1horizontal\2',t)
t=t.replace('android:id="@+id/left_drawer"','android:id="@+id/left_drawer" android:paddingBottom="120dp" android:clipToPadding="false"',1)
def compact(m):
    b=m.group(0)
    if 'my_tools_button' in b or 'terxo_tools_button' in b: return b
    b=re.sub(r'android:layout_height="[^"]+"','android:layout_height="44dp"',b)
    if 'android:textColor' not in b:
        b=b.replace('/>','android:textColor="#F5F4F0" android:textSize="13sp" app:backgroundTint="#2A2A28" app:cornerRadius="12dp" android:layout_margin="4dp" />')
    return b
t=re.sub(r'<com\.google\.android\.material\.button\.MaterialButton[^>]*/>',compact,t)
p.write_text(t); print('[*] Drawer compact + toolbar color')
PYEOF3
done

# Terxo V1.0: deterministic drawer rewrite (generator layout differs from
# upstream master: vertical huge buttons, My Tools row lost). Replace the
# whole left_drawer with known compact structure, preserving all IDs,
# including drawer_buttons (TermuxActivity.java:706 in Build #39 failed
# compileDebugJavaWithJavac with "cannot find symbol R.id.drawer_buttons"
# because the first rewrite dropped that container ID).
for LAYOUT in $(find termux-apps-main -name activity_termux.xml); do
python3 - "$LAYOUT" <<'PYEOF6'
import pathlib,sys,re
p=pathlib.Path(sys.argv[1]); t=p.read_text()
def btn(i,txt,col="#F5F4F0"):
    return '<com.google.android.material.button.MaterialButton android:id="@+id/%s" style="?android:attr/buttonBarButtonStyle" android:layout_width="0dp" android:layout_height="44dp" android:minHeight="44dp" android:paddingTop="0dp" android:paddingBottom="0dp" android:layout_weight="1" android:layout_margin="4dp" android:textColor="%s" android:textSize="12sp" app:backgroundTint="#2A2A28" app:cornerRadius="12dp" android:text="%s" />' % (i,col,txt)
drawer = (
'<LinearLayout android:id="@+id/left_drawer" android:layout_width="260dp" android:layout_height="match_parent" android:layout_gravity="start" android:orientation="vertical" android:background="#0B3D2E" android:padding="8dp">'
'<LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content" android:orientation="horizontal">'
'<ImageButton android:id="@+id/settings_button" android:layout_width="40dp" android:layout_height="40dp" android:src="@drawable/ic_settings" android:background="@null" android:contentDescription="@string/action_open_settings" app:tint="#2EE66B" /></LinearLayout>'
'<ListView android:id="@+id/terminal_sessions_list" android:layout_width="match_parent" android:layout_height="0dp" android:layout_weight="1" android:choiceMode="singleChoice" android:longClickable="true" android:divider="#2A2A28" android:dividerHeight="1dp" />'
'<LinearLayout android:id="@+id/drawer_buttons" android:layout_width="match_parent" android:layout_height="wrap_content" android:orientation="vertical">'
'<LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content" android:orientation="horizontal">'
+ btn("my_tools_button","My Tools") + btn("terxo_tools_button","Terxo Tools","#2EE66B") + '</LinearLayout>'
'<LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content" android:orientation="horizontal">'
+ btn("toggle_keyboard_button","@string/action_toggle_soft_keyboard") + btn("new_session_button","@string/action_new_session") + btn("new_window_button","New Window") + '</LinearLayout>'
'</LinearLayout>'
'</LinearLayout>')
t2,n=re.subn(r'<LinearLayout[^>]*android:id="@\+id/left_drawer".*?</LinearLayout>\s*(?=</androidx\.drawerlayout)',lambda m:drawer+"\n",t,count=1,flags=re.S)
print('[*] V1.0 drawer rewrite:',n)
assert n==1
for required_id in ("left_drawer","settings_button","terminal_sessions_list","drawer_buttons","my_tools_button","terxo_tools_button","toggle_keyboard_button","new_session_button","new_window_button"):
    assert '@+id/'+required_id in t2, required_id
p.write_text(t2)
PYEOF6
done

# Terxo V1.0 theme: muse dark everywhere from first install, no black flash
find termux-apps-main -path '*/res/*/*.xml' -exec sed -i 's|@color/black|@color/terxo_primary|g; s|#FF000000|#FF0B3D2E|g; s|name="black">#000000|name="black">#0B3D2E|g' {} + 2>/dev/null || true

# Terxo V1.0 containers: compact session rows + button containers
mkdir -p "$RES/layout"
cat > "$RES/layout/terxo_session_item.xml" <<'ITEMEOF'
<TextView xmlns:android="http://schemas.android.com/apk/res/android" android:id="@android:id/text1" android:layout_width="match_parent" android:layout_height="48dp" android:gravity="center_vertical" android:paddingStart="12dp" android:paddingEnd="12dp" android:textColor="#F5F4F0" android:textSize="14sp" android:background="#0B3D2E" />
ITEMEOF
find termux-apps-main -name 'TermuxSessionsListViewController.java' -exec sed -i 's|android.R.layout.simple_list_item_1|R.layout.terxo_session_item|g' {} + 2>/dev/null || true

# Terxo V1.0 Minimal Pro fixes
find termux-apps-main -path '*/res/layout/activity_termux.xml' -exec sed -i 's/android:layout_marginHorizontal="3dp"/android:layout_marginHorizontal="0dp"/g' {} + 2>/dev/null || true
find termux-apps-main -path '*/res/*/*.xml' -exec sed -i 's|#FF000000|#FF0B3D2E|g; s|name="black">#000000|name="black">#0B3D2E|g; s|@color/black|@color/terxo_primary|g' {} + 2>/dev/null || true
python3 - <<'PYEOF'
import glob,re
for f in glob.glob('termux-apps-main/**/activity_termux.xml',recursive=True):
 t=open(f).read()
 t=t.replace('btn("toggle_keyboard_button","Keyboard")','btn("toggle_keyboard_button","Keyboard")')
 # hide keyboard button, fit text one line
 t=re.sub(r'(<com\.google\.android\.material\.button\.MaterialButton[^>]*android:id="@\+id/toggle_keyboard_button")',r'\1 android:visibility="gone"',t)
 t=t.replace('android:textSize="12sp"','android:textSize="11sp" android:maxLines="1" android:ellipsize="end"')
 open(f,'w').write(t)
PYEOF
# session row forest compact
cat > "$RES/layout/terxo_session_item.xml" <<'ITEMEOF'
<TextView xmlns:android="http://schemas.android.com/apk/res/android" android:id="@android:id/text1" android:layout_width="match_parent" android:layout_height="48dp" android:gravity="center_vertical" android:paddingStart="12dp" android:paddingEnd="12dp" android:textColor="#FFFFFF" android:textSize="14sp" android:background="#14532D" />
ITEMEOF
# listeners after rewrite, battery/storage/update popup on create
ACTIVITY3=$(find termux-apps-main -name TermuxActivity.java | head -1)
if [ -n "$ACTIVITY3" ]; then
python3 - "$ACTIVITY3" <<'PYEOF'
import sys
f=sys.argv[1];t=open(f).read()
if 'terxo_tools_button).setOnClickListener' not in t:
 inject='''findViewById(R.id.my_tools_button).setOnClickListener(v -> { getDrawer().closeDrawers(); if (getCurrentSession()!=null) getCurrentSession().write("terxo mytools\\r"); });
        findViewById(R.id.terxo_tools_button).setOnClickListener(v -> { getDrawer().closeDrawers(); if (getCurrentSession()!=null) getCurrentSession().write("terxo tools\\r"); });
        '''
 t=t.replace('setSettingsButtonView();',inject+'setSettingsButtonView();',1)
if 'REQUEST_IGNORE_BATTERY_OPTIMIZATIONS' not in t:
 inject2='''try { android.os.PowerManager pm=(android.os.PowerManager)getSystemService(POWER_SERVICE); if(pm!=null && !pm.isIgnoringBatteryOptimizations(getPackageName())) startActivity(new android.content.Intent(android.provider.Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, android.net.Uri.parse("package:"+getPackageName()))); } catch(Exception e) {}
        try { if (android.os.Build.VERSION.SDK_INT>=23 && checkSelfPermission(android.Manifest.permission.WRITE_EXTERNAL_STORAGE)!=android.content.pm.PackageManager.PERMISSION_GRANTED) requestPermissions(new String[]{android.Manifest.permission.WRITE_EXTERNAL_STORAGE, android.Manifest.permission.READ_EXTERNAL_STORAGE}, 7001); } catch(Exception e) {}
        new Thread(() -> { try { java.net.URL u=new java.net.URL("https://api.github.com/repos/J4K-iTeach/Terxo/releases/latest"); java.net.HttpURLConnection c=(java.net.HttpURLConnection)u.openConnection(); c.setConnectTimeout(4000); java.io.BufferedReader r=new java.io.BufferedReader(new java.io.InputStreamReader(c.getInputStream())); StringBuilder sb=new StringBuilder(); String line; while((line=r.readLine())!=null) sb.append(line); String tag=new org.json.JSONObject(sb.toString()).optString("tag_name",""); if(!tag.isEmpty() && !tag.contains("0.7")) runOnUiThread(() -> new android.app.AlertDialog.Builder(this).setTitle("Terxo update available").setMessage("New release "+tag+" is available.").setPositiveButton("Update",(d,w)->startActivity(new android.content.Intent(android.content.Intent.ACTION_VIEW,android.net.Uri.parse("https://github.com/J4K-iTeach/Terxo/releases")))).setNegativeButton("Later",null).show()); } catch(Exception e) {} }).start();
        '''
 t=t.replace('setSettingsButtonView();',inject2+'setSettingsButtonView();',1)
open(f,'w').write(t)
PYEOF
fi

# Terxo V1.0 clean Minimal Pro structure
find termux-apps-main -path '*/res/layout/activity_termux.xml' -exec sed -i 's/android:layout_marginHorizontal="3dp"/android:layout_marginHorizontal="0dp"/g' {} + 2>/dev/null || true
find termux-apps-main -path '*/res/*/*.xml' -exec sed -i 's|#FF000000|#FF0B3D2E|g; s|name="black">#000000|name="black">#0B3D2E|g; s|@color/black|@color/terxo_primary|g' {} + 2>/dev/null || true
mkdir -p "$RES/font" "$RES/drawable" "$RES/layout"
curl -sL -o "$RES/font/terxo_mono.ttf" https://github.com/JetBrains/JetBrainsMono/raw/master/fonts/ttf/JetBrainsMono-Regular.ttf || true
cat > "$RES/drawable/terxo_container.xml" <<'XE'
<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle"><corners android:radius="16dp"/><solid android:color="#14532D"/><stroke android:width="1dp" android:color="#2EE66B"/></shape>
XE
cat > "$RES/layout/terxo_session_item.xml" <<'XE'
<TextView xmlns:android="http://schemas.android.com/apk/res/android" android:id="@android:id/text1" android:layout_width="match_parent" android:layout_height="48dp" android:gravity="center_vertical" android:paddingStart="12dp" android:textColor="#FFFFFF" android:textSize="14sp" android:background="@drawable/terxo_container" />
XE
python3 - <<'PYEOF'
import glob,re
for f in glob.glob('termux-apps-main/**/activity_termux.xml',recursive=True):
 t=open(f).read()
 t=re.sub(r'(<com\.google\.android\.material\.button\.MaterialButton[^>]*android:id="@\+id/toggle_keyboard_button")',r'\1 android:visibility="gone"',t)
 t=t.replace('android:textSize="12sp"','android:textSize="11sp" android:maxLines="1" android:ellipsize="end"')
 open(f,'w').write(t)
PYEOF
ACTIVITY3=$(find termux-apps-main -name TermuxActivity.java | head -1)
if [ -n "$ACTIVITY3" ]; then
python3 - "$ACTIVITY3" <<'PYEOF'
import sys
f=sys.argv[1];t=open(f).read()
if 'REQUEST_IGNORE_BATTERY_OPTIMIZATIONS' not in t:
 inject='''findViewById(R.id.my_tools_button).setOnClickListener(v -> { getDrawer().closeDrawers(); if (getCurrentSession()!=null) getCurrentSession().write("terxo mytools\\r"); });
        findViewById(R.id.terxo_tools_button).setOnClickListener(v -> { getDrawer().closeDrawers(); if (getCurrentSession()!=null) getCurrentSession().write("terxo tools\\r"); });
        try { android.os.PowerManager pm=(android.os.PowerManager)getSystemService(POWER_SERVICE); if(pm!=null && !pm.isIgnoringBatteryOptimizations(getPackageName())) startActivity(new android.content.Intent(android.provider.Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, android.net.Uri.parse("package:"+getPackageName()))); } catch(Exception e) {}
        try { if (android.os.Build.VERSION.SDK_INT>=23 && checkSelfPermission(android.Manifest.permission.WRITE_EXTERNAL_STORAGE)!=android.content.pm.PackageManager.PERMISSION_GRANTED) requestPermissions(new String[]{android.Manifest.permission.WRITE_EXTERNAL_STORAGE, android.Manifest.permission.READ_EXTERNAL_STORAGE}, 9001); } catch(Exception e) {}
        new Thread(() -> { try { java.net.URL u=new java.net.URL("https://api.github.com/repos/J4K-iTeach/Terxo/releases/latest"); java.net.HttpURLConnection c=(java.net.HttpURLConnection)u.openConnection(); c.setConnectTimeout(4000); java.io.BufferedReader r=new java.io.BufferedReader(new java.io.InputStreamReader(c.getInputStream())); StringBuilder sb=new StringBuilder(); String line; while((line=r.readLine())!=null) sb.append(line); String tag=new org.json.JSONObject(sb.toString()).optString("tag_name",""); if(!tag.isEmpty() && !tag.contains("0.9")) runOnUiThread(() -> new android.app.AlertDialog.Builder(this).setTitle("Terxo update available").setMessage("New release "+tag+" is available.").setPositiveButton("Update",(d,w)->startActivity(new android.content.Intent(android.content.Intent.ACTION_VIEW,android.net.Uri.parse("https://github.com/J4K-iTeach/Terxo/releases")))).setNegativeButton("Later",null).show()); } catch(Exception e) {} }).start();
        '''
 t=t.replace('setSettingsButtonView();',inject+'setSettingsButtonView();',1)
open(f,'w').write(t)
PYEOF
fi

# Terxo V1.0 duplicate visibility guard: Build #45 failed at
# :app:parseDebugLocalResources / :app:mergeDebugResources with
# 'Attribute "visibility" was already specified' on a MaterialButton in
# activity_termux.xml, because the two Minimal Pro blocks above each insert
# android:visibility="gone" after toggle_keyboard_button. Collapse the
# duplicate and parse the layout here so any duplicate attribute fails
# this script immediately instead of after the bootstrap build.
python3 - <<'PYEOF'
import glob,re
import xml.etree.ElementTree as ET
for f in glob.glob('termux-apps-main/**/activity_termux.xml',recursive=True):
 t=open(f).read()
 while ' android:visibility="gone" android:visibility="gone"' in t:
  t=t.replace(' android:visibility="gone" android:visibility="gone"',' android:visibility="gone"')
 open(f,'w').write(t)
 ET.parse(f)
 m=re.search(r'<com\.google\.android\.material\.button\.MaterialButton[^>]*android:id="@\+id/toggle_keyboard_button"[^>]*/>',t)
 assert m and m.group(0).count('android:visibility=')==1, f
 print('[*] V1.0 duplicate visibility guard:',f)
PYEOF


# Terxo V1.0 whole-source UI overwrite
ACT=$(find termux-apps-main -path '*/res/layout/activity_termux.xml' | head -1)
ITEM=$(find termux-apps-main -path '*/res/layout/item_terminal_sessions_list.xml' | head -1)
cat > "$ITEM" <<'XE'
<com.google.android.material.textview.MaterialTextView xmlns:android="http://schemas.android.com/apk/res/android" android:id="@+id/session_title" android:layout_width="match_parent" android:layout_height="48dp" android:layout_margin="8dp" android:background="#14532D" android:ellipsize="end" android:gravity="start|center_vertical" android:paddingStart="12dp" android:textColor="#FFFFFF" android:textSize="14sp" />
XE
python3 - "$ACT" <<'PYEOF'
import sys,re
p=sys.argv[1];t=open(p).read()
t=t.replace('android:layout_marginHorizontal="3dp"','android:layout_marginHorizontal="0dp"')
t=t.replace('android:layout_width="240dp"','android:layout_width="300dp"')
t=re.sub(r'android:background="[^"]*termuxActivityDrawerBackground[^"]*"','android:background="#0B3D2E"',t)
if 'android:text="TERXO"' not in t:
 t=t.replace('<ListView','<TextView android:layout_width="match_parent" android:layout_height="72dp" android:gravity="center_vertical" android:paddingStart="16dp" android:text="TERXO" android:textColor="#FFFFFF" android:textSize="26sp" android:textStyle="bold" /><TextView android:layout_width="match_parent" android:layout_height="wrap_content" android:paddingStart="16dp" android:text="Sessions" android:textColor="#A7F3D0" android:textSize="13sp" /><ListView',1)
open(p,'w').write(t)
PYEOF
for d in session_background_selected session_background_unselected; do f=$(find termux-apps-main -name "$d.xml" | head -1); [ -n "$f" ] && printf '<shape xmlns:android="http://schemas.android.com/apk/res/android"><solid android:color="#14532D"/><corners android:radius="12dp"/></shape>\n' > "$f"; done

# ===== TERXO_V10_UI: mockup rebuild (7 screens), whole-layout overwrite =====
# Runs last: replaces left_drawer + session item outright, overlays top bar
# and chip row on the terminal, adds splash/bootstrap/permissions/update
# dialogs, strips the old immediate battery/update injection. Every anchor
# is asserted; a missing anchor fails the build instead of silently skipping.
mkdir -p "$RES/layout" "$RES/drawable"
cat > "$RES/drawable/terxo_card.xml" <<'XE'
<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle"><corners android:radius="16dp"/><solid android:color="#0E4A36"/><stroke android:width="1dp" android:color="#1E6B4F"/></shape>
XE
cat > "$RES/drawable/terxo_card_dark.xml" <<'XE'
<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle"><corners android:radius="20dp"/><solid android:color="#0B3D2E"/><stroke android:width="1dp" android:color="#1E6B4F"/></shape>
XE
cat > "$RES/drawable/terxo_icon_tile.xml" <<'XE'
<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle"><corners android:radius="12dp"/><solid android:color="#14532D"/></shape>
XE
cat > "$RES/drawable/terxo_chip.xml" <<'XE'
<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle"><corners android:radius="10dp"/><solid android:color="#0E4A36"/><stroke android:width="1dp" android:color="#1E6B4F"/></shape>
XE
cat > "$RES/drawable/terxo_green_btn.xml" <<'XE'
<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle"><corners android:radius="14dp"/><solid android:color="#00E67A"/></shape>
XE
cat > "$RES/drawable/terxo_outline_btn.xml" <<'XE'
<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle"><corners android:radius="14dp"/><solid android:color="#0B3D2E"/><stroke android:width="1dp" android:color="#3E7A63"/></shape>
XE
for d in session_background_selected session_background_unselected current_session current_session_black; do
  f=$(find termux-apps-main -name "$d.xml" | head -1); [ -n "$f" ] && printf '<shape xmlns:android="http://schemas.android.com/apk/res/android"><solid android:color="#14532D"/><corners android:radius="12dp"/></shape>\n' > "$f"
done
# Session item actually used by the adapter (item_terminal_sessions_list)
ITEM=$(find termux-apps-main -path '*/res/layout/item_terminal_sessions_list.xml' | head -1)
[ -n "$ITEM" ] || { echo "[!] item_terminal_sessions_list.xml not found"; exit 1; }
cat > "$ITEM" <<'XE'
<com.google.android.material.textview.MaterialTextView xmlns:android="http://schemas.android.com/apk/res/android" android:id="@+id/session_title" android:layout_width="match_parent" android:layout_height="48dp" android:layout_marginStart="12dp" android:layout_marginEnd="12dp" android:layout_marginTop="4dp" android:layout_marginBottom="4dp" android:background="@drawable/terxo_card" android:ellipsize="end" android:gravity="start|center_vertical" android:maxLines="1" android:paddingStart="14dp" android:paddingEnd="14dp" android:textColor="#FFFFFF" android:textSize="14sp" />
XE
cat > "$RES/layout/terxo_session_item.xml" <<'XE'
<TextView xmlns:android="http://schemas.android.com/apk/res/android" android:id="@android:id/text1" android:layout_width="match_parent" android:layout_height="48dp" android:gravity="center_vertical" android:paddingStart="14dp" android:textColor="#FFFFFF" android:textSize="14sp" android:background="@drawable/terxo_card" />
XE
# 01 Splash
cat > "$RES/layout/terxo_splash.xml" <<'XE'
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android" android:layout_width="match_parent" android:layout_height="match_parent" android:background="#0B3D2E" android:gravity="center" android:orientation="vertical" android:padding="32dp">
<ImageView android:layout_width="150dp" android:layout_height="150dp" android:src="@drawable/ic_foreground" />
<TextView android:layout_width="wrap_content" android:layout_height="wrap_content" android:layout_marginTop="18dp" android:text="T E R X O" android:textColor="#FFFFFF" android:textSize="34sp" android:textStyle="bold" />
<TextView android:layout_width="wrap_content" android:layout_height="wrap_content" android:layout_marginTop="8dp" android:text="Terminal for Android" android:textColor="#B9D8C9" android:textSize="15sp" />
<ProgressBar style="?android:attr/progressBarStyleHorizontal" android:layout_width="140dp" android:layout_height="6dp" android:layout_marginTop="28dp" android:indeterminate="true" android:indeterminateTint="#00E67A" />
<TextView android:layout_width="wrap_content" android:layout_height="wrap_content" android:layout_marginTop="70dp" android:text="v1.0.0-beta" android:textColor="#7FA893" android:textSize="12sp" />
</LinearLayout>
XE
# 02 Bootstrap setup (real state polled in Java; indeterminate, no fake %)
cat > "$RES/layout/terxo_bootstrap.xml" <<'XE'
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android" android:layout_width="match_parent" android:layout_height="match_parent" android:background="#0B3D2E" android:orientation="vertical" android:padding="24dp">
<TextView android:layout_width="wrap_content" android:layout_height="wrap_content" android:text="T  TERXO" android:textColor="#FFFFFF" android:textSize="17sp" android:textStyle="bold" />
<TextView android:layout_width="wrap_content" android:layout_height="wrap_content" android:layout_marginTop="36dp" android:text="Installing bootstrap packages" android:textColor="#FFFFFF" android:textSize="27sp" android:textStyle="bold" />
<TextView android:layout_width="wrap_content" android:layout_height="wrap_content" android:layout_marginTop="8dp" android:text="Setting up your environment..." android:textColor="#B9D8C9" android:textSize="14sp" />
<ProgressBar android:id="@+id/terxo_boot_spin" android:layout_width="86dp" android:layout_height="86dp" android:layout_gravity="end" android:layout_marginTop="10dp" android:indeterminateTint="#00E67A" />
<ProgressBar style="?android:attr/progressBarStyleHorizontal" android:layout_width="match_parent" android:layout_height="8dp" android:layout_marginTop="14dp" android:indeterminate="true" android:indeterminateTint="#00E67A" />
<LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content" android:layout_marginTop="22dp" android:background="@drawable/terxo_card" android:orientation="vertical" android:padding="18dp">
<TextView android:layout_width="match_parent" android:layout_height="wrap_content" android:paddingTop="7dp" android:paddingBottom="7dp" android:text="✓  Updating package lists" android:textColor="#E8F5EE" android:textSize="14sp" />
<TextView android:layout_width="match_parent" android:layout_height="wrap_content" android:paddingTop="7dp" android:paddingBottom="7dp" android:text="✓  Installing bash" android:textColor="#E8F5EE" android:textSize="14sp" />
<TextView android:layout_width="match_parent" android:layout_height="wrap_content" android:paddingTop="7dp" android:paddingBottom="7dp" android:text="✓  Installing coreutils" android:textColor="#E8F5EE" android:textSize="14sp" />
<TextView android:layout_width="match_parent" android:layout_height="wrap_content" android:paddingTop="7dp" android:paddingBottom="7dp" android:text="✓  Installing ncurses-utils" android:textColor="#E8F5EE" android:textSize="14sp" />
<TextView android:layout_width="match_parent" android:layout_height="wrap_content" android:paddingTop="7dp" android:paddingBottom="7dp" android:text="✓  Installing command-not-found" android:textColor="#E8F5EE" android:textSize="14sp" />
<TextView android:id="@+id/terxo_boot_status" android:layout_width="match_parent" android:layout_height="wrap_content" android:paddingTop="7dp" android:paddingBottom="7dp" android:text="◌  Setting up proot-distro..." android:textColor="#00E67A" android:textSize="14sp" />
</LinearLayout>
<TextView android:layout_width="wrap_content" android:layout_height="wrap_content" android:layout_marginTop="18dp" android:background="@drawable/terxo_chip" android:padding="10dp" android:text="▦  Bootstrap packages    ⬇  aarch64    ◷  First setup" android:textColor="#B9D8C9" android:textSize="12sp" />
<TextView android:layout_width="match_parent" android:layout_height="54dp" android:layout_marginTop="26dp" android:background="@drawable/terxo_green_btn" android:gravity="center" android:text="Installing..." android:textColor="#06351F" android:textSize="16sp" android:textStyle="bold" />
<TextView android:layout_width="match_parent" android:layout_height="wrap_content" android:layout_marginTop="14dp" android:gravity="center" android:text="Do not close Terxo" android:textColor="#B9D8C9" android:textSize="13sp" />
</LinearLayout>
XE
# 05 Permissions
cat > "$RES/layout/terxo_permissions.xml" <<'XE'
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android" android:layout_width="match_parent" android:layout_height="match_parent" android:background="#0B3D2E" android:orientation="vertical" android:padding="24dp">
<TextView android:layout_width="wrap_content" android:layout_height="wrap_content" android:text="T  TERXO" android:textColor="#FFFFFF" android:textSize="17sp" android:textStyle="bold" />
<TextView android:layout_width="wrap_content" android:layout_height="wrap_content" android:layout_marginTop="34dp" android:text="Allow Terxo to run smoothly" android:textColor="#FFFFFF" android:textSize="27sp" android:textStyle="bold" />
<TextView android:layout_width="wrap_content" android:layout_height="wrap_content" android:layout_marginTop="8dp" android:text="Grant access for a stable terminal experience." android:textColor="#B9D8C9" android:textSize="14sp" />
<LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content" android:layout_marginTop="28dp" android:background="@drawable/terxo_card" android:orientation="vertical" android:padding="18dp">
<TextView android:layout_width="wrap_content" android:layout_height="wrap_content" android:text="🔋  Unrestricted battery use" android:textColor="#FFFFFF" android:textSize="16sp" android:textStyle="bold" />
<TextView android:layout_width="match_parent" android:layout_height="wrap_content" android:layout_marginTop="8dp" android:text="Allow Terxo to keep running in the background without battery optimisation. This helps keep sessions alive during long tasks." android:textColor="#B9D8C9" android:textSize="13sp" />
<LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content" android:layout_marginTop="16dp" android:orientation="horizontal">
<Button android:id="@+id/terxo_perm_battery" android:layout_width="0dp" android:layout_height="48dp" android:layout_weight="1" android:background="@drawable/terxo_green_btn" android:text="Allow" android:textColor="#06351F" android:textStyle="bold" />
<Button android:id="@+id/terxo_perm_battery_skip" android:layout_width="0dp" android:layout_height="48dp" android:layout_marginStart="12dp" android:layout_weight="1" android:background="@drawable/terxo_outline_btn" android:text="Not now" android:textColor="#FFFFFF" />
</LinearLayout></LinearLayout>
<LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content" android:layout_marginTop="18dp" android:background="@drawable/terxo_card" android:orientation="vertical" android:padding="18dp">
<TextView android:layout_width="wrap_content" android:layout_height="wrap_content" android:text="📁  Storage access" android:textColor="#FFFFFF" android:textSize="16sp" android:textStyle="bold" />
<TextView android:layout_width="match_parent" android:layout_height="wrap_content" android:layout_marginTop="8dp" android:text="Allow Terxo to access all files on this device. This is needed to read, write and manage files inside the terminal." android:textColor="#B9D8C9" android:textSize="13sp" />
<LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content" android:layout_marginTop="16dp" android:orientation="horizontal">
<Button android:id="@+id/terxo_perm_storage" android:layout_width="0dp" android:layout_height="48dp" android:layout_weight="1" android:background="@drawable/terxo_green_btn" android:text="Allow" android:textColor="#06351F" android:textStyle="bold" />
<Button android:id="@+id/terxo_perm_storage_skip" android:layout_width="0dp" android:layout_height="48dp" android:layout_marginStart="12dp" android:layout_weight="1" android:background="@drawable/terxo_outline_btn" android:text="Not now" android:textColor="#FFFFFF" />
</LinearLayout></LinearLayout>
<Button android:id="@+id/terxo_perm_done" android:layout_width="match_parent" android:layout_height="52dp" android:layout_marginTop="26dp" android:background="@drawable/terxo_green_btn" android:text="Continue" android:textColor="#06351F" android:textStyle="bold" />
<TextView android:layout_width="match_parent" android:layout_height="wrap_content" android:layout_marginTop="14dp" android:gravity="center" android:text="You can change this anytime in Settings" android:textColor="#7FA893" android:textSize="12sp" />
</LinearLayout>
XE
# 06 Update available
cat > "$RES/layout/terxo_update.xml" <<'XE'
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android" android:layout_width="match_parent" android:layout_height="wrap_content" android:layout_margin="20dp" android:background="@drawable/terxo_card_dark" android:orientation="vertical" android:padding="24dp">
<TextView android:layout_width="52dp" android:layout_height="52dp" android:background="@drawable/terxo_icon_tile" android:gravity="center" android:text="⬇" android:textColor="#00E67A" android:textSize="24sp" />
<TextView android:layout_width="wrap_content" android:layout_height="wrap_content" android:layout_marginTop="16dp" android:text="New Terxo release available" android:textColor="#FFFFFF" android:textSize="22sp" android:textStyle="bold" />
<TextView android:id="@+id/terxo_update_version" android:layout_width="wrap_content" android:layout_height="wrap_content" android:layout_marginTop="8dp" android:text="Version —  |  Stable" android:textColor="#B9D8C9" android:textSize="13sp" />
<TextView android:layout_width="match_parent" android:layout_height="wrap_content" android:layout_marginTop="14dp" android:text="A new version is ready to install with performance and stability improvements." android:textColor="#D7EADF" android:textSize="14sp" />
<TextView android:layout_width="match_parent" android:layout_height="wrap_content" android:layout_marginTop="16dp" android:text="✓  Faster package manager&#10;✓  Improved terminal rendering&#10;✓  Bug fixes and refinements" android:textColor="#E8F5EE" android:textSize="14sp" android:lineSpacingMultiplier="1.5" />
<Button android:id="@+id/terxo_update_now" android:layout_width="match_parent" android:layout_height="54dp" android:layout_marginTop="24dp" android:background="@drawable/terxo_green_btn" android:text="⬇  Update now" android:textColor="#06351F" android:textStyle="bold" />
<Button android:id="@+id/terxo_update_later" android:layout_width="match_parent" android:layout_height="48dp" android:layout_marginTop="6dp" android:background="@android:color/transparent" android:text="Later" android:textColor="#B9D8C9" />
</LinearLayout>
XE
# 03+07 activity layout: whole drawer overwrite + top bar + chips overlay
python3 - <<'PYEOF'
import glob,re,xml.etree.ElementTree as ET
files=glob.glob('termux-apps-main/**/activity_termux.xml',recursive=True)
assert files, "activity_termux.xml missing"
def card(i,icon,title,sub):
    return ('<com.google.android.material.button.MaterialButton android:id="@+id/%s" android:layout_width="match_parent" android:layout_height="66dp" '
    'android:layout_marginStart="12dp" android:layout_marginEnd="12dp" android:layout_marginTop="8dp" android:gravity="start|center_vertical" '
    'android:paddingStart="16dp" android:text="%s  %s&#10;%s" android:textAlignment="textStart" android:textColor="#FFFFFF" android:textSize="15sp" '
    'app:backgroundTint="#0E4A36" app:cornerRadius="16dp" app:strokeColor="#1E6B4F" app:strokeWidth="1dp" />')%(i,icon,title,sub)
drawer=('<LinearLayout android:id="@+id/left_drawer" android:layout_width="320dp" android:layout_height="match_parent" android:layout_gravity="start" '
'android:orientation="vertical" android:background="#0B3D2E">'
'<LinearLayout android:layout_width="match_parent" android:layout_height="64dp" android:gravity="center_vertical" android:orientation="horizontal" android:paddingStart="16dp" android:paddingEnd="8dp">'
'<ImageView android:layout_width="34dp" android:layout_height="34dp" android:src="@drawable/ic_foreground" />'
'<TextView android:layout_width="0dp" android:layout_height="wrap_content" android:layout_marginStart="10dp" android:layout_weight="1" android:text="T E R X O" android:textColor="#FFFFFF" android:textSize="18sp" android:textStyle="bold" />'
'<ImageButton android:id="@+id/settings_button" android:layout_width="1dp" android:layout_height="1dp" android:visibility="gone" android:src="@drawable/ic_settings" android:background="@null" android:contentDescription="@string/action_open_settings" />'
'<Button android:id="@+id/terxo_drawer_close" android:layout_width="44dp" android:layout_height="44dp" android:background="@android:color/transparent" android:text="✕" android:textColor="#FFFFFF" android:textSize="17sp" />'
'</LinearLayout>'
'<LinearLayout android:id="@+id/drawer_buttons" android:layout_width="match_parent" android:layout_height="wrap_content" android:orientation="vertical">'
+card("my_tools_button","🔧","My Tools","Scripts &amp; shortcuts")
+card("terxo_tools_button","🧰","Terxo Tools","Utilities &amp; add-ons")
+card("new_session_button","&gt;_","New Session","Start a new shell")
+card("new_window_button","▣","New Window","Open in split view")
+card("terxo_settings_card","⚙","Settings","Theme, keys &amp; behavior")
+'<com.google.android.material.button.MaterialButton android:id="@+id/toggle_keyboard_button" android:layout_width="1dp" android:layout_height="1dp" android:visibility="gone" android:text="Keyboard" />'
'</LinearLayout>'
'<TextView android:layout_width="wrap_content" android:layout_height="wrap_content" android:layout_marginStart="16dp" android:layout_marginTop="16dp" android:text="Sessions" android:textColor="#7FA893" android:textSize="12sp" android:textStyle="bold" />'
'<ListView android:id="@+id/terminal_sessions_list" android:layout_width="match_parent" android:layout_height="0dp" android:layout_weight="1" android:choiceMode="singleChoice" android:divider="@android:color/transparent" android:dividerHeight="0dp" android:longClickable="true" />'
'<LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content" android:layout_margin="12dp" android:background="@drawable/terxo_card" android:gravity="center_vertical" android:orientation="horizontal" android:padding="14dp">'
'<ImageView android:layout_width="36dp" android:layout_height="36dp" android:src="@drawable/ic_foreground" />'
'<LinearLayout android:layout_width="0dp" android:layout_height="wrap_content" android:layout_marginStart="10dp" android:layout_weight="1" android:orientation="vertical">'
'<TextView android:layout_width="wrap_content" android:layout_height="wrap_content" android:text="Terxo 1.0.0-beta" android:textColor="#FFFFFF" android:textSize="14sp" android:textStyle="bold" />'
'<TextView android:layout_width="wrap_content" android:layout_height="wrap_content" android:text="Stable  |  aarch64" android:textColor="#B9D8C9" android:textSize="12sp" /></LinearLayout>'
'<TextView android:layout_width="wrap_content" android:layout_height="wrap_content" android:text="●" android:textColor="#00E67A" android:textSize="14sp" />'
'</LinearLayout></LinearLayout>')
topbar=('<LinearLayout android:id="@+id/terxo_topbar" android:layout_width="match_parent" android:layout_height="52dp" android:layout_gravity="top" '
'android:background="#0B3D2E" android:gravity="center_vertical" android:orientation="horizontal" android:paddingStart="6dp" android:paddingEnd="6dp">'
'<Button android:id="@+id/terxo_menu_btn" android:layout_width="44dp" android:layout_height="44dp" android:background="@android:color/transparent" android:text="☰" android:textColor="#FFFFFF" android:textSize="19sp" />'
'<TextView android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1" android:gravity="center" android:text="Terxo  ●" android:textColor="#FFFFFF" android:textSize="16sp" android:textStyle="bold" />'
'<Button android:id="@+id/terxo_new_btn" android:layout_width="44dp" android:layout_height="44dp" android:background="@android:color/transparent" android:text="+" android:textColor="#FFFFFF" android:textSize="22sp" />'
'<Button android:id="@+id/terxo_more_btn" android:layout_width="44dp" android:layout_height="44dp" android:background="@android:color/transparent" android:text="⋮" android:textColor="#FFFFFF" android:textSize="20sp" />'
'</LinearLayout>')
def chip(i,txt):
    return ('<Button android:id="@+id/%s" android:layout_width="0dp" android:layout_height="40dp" android:layout_margin="3dp" android:layout_weight="1" '
    'android:background="@drawable/terxo_chip" android:maxLines="1" android:text="%s" android:textColor="#E8F5EE" android:textSize="12sp" />')%(i,txt)
chips=('<LinearLayout android:id="@+id/terxo_chips" android:layout_width="match_parent" android:layout_height="48dp" android:layout_gravity="bottom" '
'android:background="#0B3D2E" android:gravity="center_vertical" android:orientation="horizontal" android:paddingStart="6dp" android:paddingEnd="6dp">'
+chip("terxo_chip_packages","▦ Packages")+chip("terxo_chip_files","📁 Files")+chip("terxo_chip_settings","⚙ Settings")+chip("terxo_chip_more","••• More")
+'</LinearLayout>')
for f in files:
    t=open(f).read()
    t,n=re.subn(r'<LinearLayout[^>]*android:id="@\+id/left_drawer".*?</LinearLayout>\s*(?=</androidx\.drawerlayout)',lambda m:drawer+"\n",t,count=1,flags=re.S)
    assert n==1, ("drawer anchor",f)
    m=re.search(r'<[^>]*android:id="@\+id/terminal_view"[^>]*/>',t)
    assert m, ("terminal_view anchor",f)
    tag=m.group(0)
    if 'android:paddingTop' not in tag:
        tag2=tag[:-2]+' android:paddingTop="52dp" android:paddingBottom="48dp" android:background="#0B3D2E" />'
        t=t.replace(tag,tag2,1)
    # topbar+chips as DrawerLayout overlays, before left_drawer so drawer covers them
    t=t.replace('<LinearLayout android:id="@+id/left_drawer"',topbar+chips+'<LinearLayout android:id="@+id/left_drawer"',1)
    open(f,'w').write(t); ET.parse(f)
    for rid in ("left_drawer","settings_button","terminal_sessions_list","drawer_buttons","my_tools_button","terxo_tools_button","toggle_keyboard_button","new_session_button","new_window_button","terxo_settings_card","terxo_drawer_close","terxo_menu_btn","terxo_new_btn","terxo_more_btn","terxo_chip_packages","terxo_chip_files","terxo_chip_settings","terxo_chip_more"):
        assert t.count('@+id/'+rid)==1, (rid,t.count('@+id/'+rid))
    assert '#2A2A28' not in t and 'android:visibility="gone" android:visibility' not in t
    print('[*] TERXO_V10_UI layout overwrite:',f)
PYEOF
# Java wiring after layout rewrite + strip old immediate battery/update blocks
ACT=$(find termux-apps-main -name TermuxActivity.java | head -1)
[ -n "$ACT" ] || { echo "[!] TermuxActivity.java not found"; exit 1; }
python3 - "$ACT" <<'PYEOF'
import sys,re
f=sys.argv[1]; t=open(f).read()
t,n=re.subn(r'try \{ android\.os\.PowerManager pm=.*?new Thread\(\(\) -> \{ try \{ java\.net\.URL u=new java\.net\.URL\("https://api\.github\.com/repos/J4K-iTeach/Terxo/releases/latest"\).*?\}\)\.start\(\);','',t,flags=re.S)
print('[*] TERXO_V10_UI stripped old battery/update injects:',n)
assert 'TERXO_V10_UI' not in t
assert 'setSettingsButtonView();' in t
java=r'''
        // TERXO_V10_UI wiring (listeners after layout overwrite)
        try { getWindow().setBackgroundDrawable(new android.graphics.drawable.ColorDrawable(0xFF0B3D2E)); } catch (Exception e) {}
        findViewById(R.id.terxo_menu_btn).setOnClickListener(v -> getDrawer().openDrawer(android.view.Gravity.START));
        findViewById(R.id.terxo_drawer_close).setOnClickListener(v -> getDrawer().closeDrawers());
        findViewById(R.id.terxo_new_btn).setOnClickListener(v -> findViewById(R.id.new_session_button).performClick());
        findViewById(R.id.new_window_button).setOnClickListener(v -> { getDrawer().closeDrawers(); findViewById(R.id.new_session_button).performClick(); });
        findViewById(R.id.terxo_settings_card).setOnClickListener(v -> { getDrawer().closeDrawers(); findViewById(R.id.settings_button).performClick(); });
        findViewById(R.id.terxo_chip_packages).setOnClickListener(v -> { if (getCurrentSession()!=null) getCurrentSession().write("terxo tools\r"); });
        findViewById(R.id.terxo_chip_files).setOnClickListener(v -> { if (getCurrentSession()!=null) getCurrentSession().write("cd ~/storage 2>/dev/null || cd ~; ls -la\r"); });
        findViewById(R.id.terxo_chip_settings).setOnClickListener(v -> findViewById(R.id.settings_button).performClick());
        android.view.View.OnClickListener terxoMore = v -> {
            android.widget.PopupMenu pm = new android.widget.PopupMenu(this, v);
            pm.getMenu().add("Terxo Tools"); pm.getMenu().add("My Tools"); pm.getMenu().add("Update Packages");
            pm.getMenu().add("Network Test"); pm.getMenu().add("Clear Screen"); pm.getMenu().add("Settings");
            pm.setOnMenuItemClickListener(item -> {
                String s = String.valueOf(item.getTitle());
                if (s.equals("Settings")) { findViewById(R.id.settings_button).performClick(); return true; }
                String cmd = s.equals("My Tools") ? "terxo mytools\r" : s.equals("Update Packages") ? "pkg update && pkg upgrade -y\r"
                    : s.equals("Network Test") ? "terxo net\r" : s.equals("Clear Screen") ? "clear\r" : "terxo tools\r";
                if (getCurrentSession()!=null) getCurrentSession().write(cmd);
                return true;
            });
            pm.show();
        };
        findViewById(R.id.terxo_more_btn).setOnClickListener(terxoMore);
        findViewById(R.id.terxo_chip_more).setOnClickListener(terxoMore);
        // Splash -> bootstrap (real bash-exists poll) -> permissions -> update check
        final android.content.SharedPreferences terxoPrefs = getSharedPreferences("terxo_ui", MODE_PRIVATE);
        final android.app.Dialog terxoSplash = new android.app.Dialog(this, android.R.style.Theme_Black_NoTitleBar_Fullscreen);
        terxoSplash.setContentView(R.layout.terxo_splash); terxoSplash.setCancelable(false);
        try { terxoSplash.show(); } catch (Exception e) {}
        new android.os.Handler(android.os.Looper.getMainLooper()).postDelayed(() -> {
            try { terxoSplash.dismiss(); } catch (Exception e) {}
            final boolean terxoBootDone = new java.io.File(getFilesDir(), "usr/bin/bash").exists();
            final Runnable terxoAfterBoot = () -> {
                if (!terxoPrefs.getBoolean("perm_done", false)) {
                    final android.app.Dialog pd = new android.app.Dialog(this, android.R.style.Theme_Black_NoTitleBar_Fullscreen);
                    pd.setContentView(R.layout.terxo_permissions); pd.setCancelable(false);
                    pd.findViewById(R.id.terxo_perm_battery).setOnClickListener(v -> {
                        try { startActivity(new android.content.Intent(android.provider.Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, android.net.Uri.parse("package:"+getPackageName()))); } catch (Exception e) {}
                    });
                    pd.findViewById(R.id.terxo_perm_storage).setOnClickListener(v -> {
                        try {
                            if (android.os.Build.VERSION.SDK_INT >= 30) startActivity(new android.content.Intent(android.provider.Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION, android.net.Uri.parse("package:"+getPackageName())));
                            else requestPermissions(new String[]{android.Manifest.permission.WRITE_EXTERNAL_STORAGE, android.Manifest.permission.READ_EXTERNAL_STORAGE}, 7001);
                        } catch (Exception e) {}
                    });
                    android.view.View.OnClickListener terxoSkip = v -> v.setVisibility(android.view.View.GONE);
                    pd.findViewById(R.id.terxo_perm_battery_skip).setOnClickListener(terxoSkip);
                    pd.findViewById(R.id.terxo_perm_storage_skip).setOnClickListener(terxoSkip);
                    pd.findViewById(R.id.terxo_perm_done).setOnClickListener(v -> { terxoPrefs.edit().putBoolean("perm_done", true).apply(); pd.dismiss(); });
                    try { pd.show(); } catch (Exception e) {}
                }
                new Thread(() -> { try {
                    java.net.HttpURLConnection c = (java.net.HttpURLConnection) new java.net.URL("https://api.github.com/repos/J4K-iTeach/Terxo/releases/latest").openConnection();
                    c.setConnectTimeout(4000); c.setRequestProperty("User-Agent", "Terxo");
                    java.io.BufferedReader r = new java.io.BufferedReader(new java.io.InputStreamReader(c.getInputStream()));
                    StringBuilder sb = new StringBuilder(); String line; while ((line = r.readLine()) != null) sb.append(line);
                    String tag = new org.json.JSONObject(sb.toString()).optString("tag_name", "").replaceAll("[^0-9.]", "");
                    String[] a = tag.split("\\."); int[] cur = {1,0,0}; boolean newer = false;
                    for (int i = 0; i < 3 && i < a.length; i++) { int v = a[i].isEmpty() ? 0 : Integer.parseInt(a[i]); if (v > cur[i]) { newer = true; break; } if (v < cur[i]) break; }
                    if (newer) runOnUiThread(() -> {
                        final android.app.Dialog ud = new android.app.Dialog(this, android.R.style.Theme_Translucent_NoTitleBar);
                        ud.setContentView(R.layout.terxo_update);
                        ((android.widget.TextView) ud.findViewById(R.id.terxo_update_version)).setText("Version " + tag + "  |  Stable");
                        ud.findViewById(R.id.terxo_update_now).setOnClickListener(v -> { startActivity(new android.content.Intent(android.content.Intent.ACTION_VIEW, android.net.Uri.parse("https://github.com/J4K-iTeach/Terxo/releases"))); ud.dismiss(); });
                        ud.findViewById(R.id.terxo_update_later).setOnClickListener(v -> ud.dismiss());
                        try { ud.show(); } catch (Exception e) {}
                    });
                } catch (Exception e) {} }).start();
            };
            if (terxoBootDone) { terxoAfterBoot.run(); return; }
            final android.app.Dialog bd = new android.app.Dialog(this, android.R.style.Theme_Black_NoTitleBar_Fullscreen);
            bd.setContentView(R.layout.terxo_bootstrap); bd.setCancelable(false);
            try { bd.show(); } catch (Exception e) {}
            final android.os.Handler bh = new android.os.Handler(android.os.Looper.getMainLooper());
            final Runnable[] bp = new Runnable[1];
            bp[0] = () -> {
                if (new java.io.File(getFilesDir(), "usr/bin/bash").exists()) { try { bd.dismiss(); } catch (Exception e) {} terxoAfterBoot.run(); }
                else bh.postDelayed(bp[0], 1000);
            };
            bh.postDelayed(bp[0], 1000);
        }, 900);
'''
t=t.replace('setSettingsButtonView();', java+'\n        setSettingsButtonView();',1)
open(f,'w').write(t)
print('[*] TERXO_V10_UI java wiring injected')
PYEOF
for x in "$RES"/layout/terxo_splash.xml "$RES"/layout/terxo_bootstrap.xml "$RES"/layout/terxo_permissions.xml "$RES"/layout/terxo_update.xml "$ITEM"; do python3 -c "import xml.etree.ElementTree as ET,sys; ET.parse(sys.argv[1])" "$x" || exit 1; done
grep -rq 'TERXO_V10_UI' termux-apps-main --include=TermuxActivity.java || { echo "[!] TERXO_V10_UI marker missing"; exit 1; }
echo "[*] TERXO_V10_UI mockup rebuild applied"
