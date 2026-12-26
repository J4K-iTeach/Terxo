#!/bin/bash
# Terxo flat apt repository metadata generator (Batch 0).
#
# Usage: bash scripts/make-apt-repo.sh <debs-dir> [output-dir]
#   <debs-dir>   directory containing *.deb built for com.j4k.terxo
#                (e.g. termux-packages-main/output after a build)
#   [output-dir] where debs + metadata are collected (default: <debs-dir>,
#                i.e. generate metadata in place)
#
# Produces in <output-dir>: *.deb, Packages, Packages.gz, Packages.xz
# (if xz exists) and Release. Flat repo layout, so sources.list is:
#   deb [trusted=yes] https://github.com/J4K-iTeach/Terxo/releases/download/repo/ ./
#
# TODO(signing): Release is UNSIGNED for the first phone test, hence
# [trusted=yes] in sources.list. Before public announcement: generate a
# dedicated Terxo GPG key, store private key+passphrase as GitHub Actions
# secrets (never in git/chat), sign here (gpg --clearsign -o InRelease
# Release; gpg -abs -o Release.gpg Release), ship the public key inside
# the bootstrap via termux-keyring, and drop [trusted=yes].
# See REPO-PLAN.md section 4.
set -e -u -o pipefail

DEBS_DIR="${1:-}"
OUT_DIR="${2:-$DEBS_DIR}"
if [ -z "$DEBS_DIR" ] || [ ! -d "$DEBS_DIR" ]; then
    echo "Usage: $0 <debs-dir> [output-dir]" >&2
    exit 1
fi
mkdir -p "$OUT_DIR"
DEBS_DIR="$(cd "$DEBS_DIR" && pwd)"
OUT_DIR="$(cd "$OUT_DIR" && pwd)"

shopt -s nullglob
debs=("$DEBS_DIR"/*.deb)
if [ "${#debs[@]}" -eq 0 ]; then
    echo "[!] No .deb files in $DEBS_DIR" >&2
    exit 1
fi
echo "[*] ${#debs[@]} debs in $DEBS_DIR"

# Poison check: never publish official Termux debs (built for com.termux)
# into the Terxo repo; one can break installs with wrong-prefix paths.
# Override only if you inspected the hit yourself:
#   TERXO_REPO_ALLOW_POISON=1 bash scripts/make-apt-repo.sh ...
if command -v dpkg-deb >/dev/null 2>&1 && [ -z "${TERXO_REPO_ALLOW_POISON:-}" ]; then
    poison=0
    for deb in "${debs[@]}"; do
        # No grep -q here: with pipefail, grep exiting on first match can
        # SIGPIPE dpkg-deb and mask the hit.
        if { dpkg-deb -c "$deb" 2>/dev/null; dpkg-deb -I "$deb" 2>/dev/null; } \
            | grep '/data/data/com\.termux/' >/dev/null; then
            echo "[!] POISON: $deb references /data/data/com.termux/ (official Termux deb?)" >&2
            poison=1
        fi
    done
    if [ "$poison" -ne 0 ]; then
        echo "[!] Refusing to publish. Inspect the debs above first." >&2
        exit 1
    fi
    echo "[*] Poison check passed (no com.termux prefix paths)"
fi

if [ "$OUT_DIR" != "$DEBS_DIR" ]; then
    cp -f "${debs[@]}" "$OUT_DIR/"
fi

# GitHub release assets cannot contain ':' (epoch versions like
# apache2_1:2.4.72); upload fails and stops remaining assets.
# Rename colon to dot BEFORE indexing so Packages Filename matches
# the uploaded asset name. Drop colon duplicate if dot version exists.
for deb in "$OUT_DIR"/*:*.deb; do
    [ -e "$deb" ] || continue
    target="${deb//:/.}"
    if [ -e "$target" ]; then
        rm -f "$deb"
    else
        mv -f "$deb" "$target"
    fi
done

cd "$OUT_DIR"
# No --arch filter: single-arch repo, and Architecture: all debs
# (e.g. termux-keyring) must be indexed too.
dpkg-scanpackages --multiversion . /dev/null > Packages
gzip -kf Packages
if command -v xz >/dev/null 2>&1; then
    xz -kf Packages
fi

if command -v apt-ftparchive >/dev/null 2>&1; then
    # Write via temp file outside the scanned set so Release does not
    # hash itself (shell redirection would create it before the scan).
    rm -f Release
    apt-ftparchive release \
        -o APT::FTPArchive::Release::Origin="Terxo" \
        -o APT::FTPArchive::Release::Label="Terxo" \
        -o APT::FTPArchive::Release::Suite="stable" \
        -o APT::FTPArchive::Release::Codename="stable" \
        -o APT::FTPArchive::Release::Architectures="aarch64 all" \
        -o APT::FTPArchive::Release::Components="main" \
        . > /tmp/terxo-Release.$$
    mv /tmp/terxo-Release.$$ Release
else
    # Fallback: hand-written Release with hashes (apt-ftparchive is in
    # apt-utils; GitHub ubuntu runners usually have it, but do not depend
    # on it).
    {
        echo "Origin: Terxo"
        echo "Label: Terxo"
        echo "Suite: stable"
        echo "Codename: stable"
        echo "Architectures: aarch64 all"
        echo "Components: main"
        echo "Date: $(date -Ru)"
        for algo in MD5Sum SHA1 SHA256; do
            echo "$algo:"
            for f in Packages Packages.gz Packages.xz; do
                [ -f "$f" ] || continue
                case "$algo" in
                    MD5Sum) hash="$(md5sum "$f" | cut -d' ' -f1)" ;;
                    SHA1)   hash="$(sha1sum "$f" | cut -d' ' -f1)" ;;
                    SHA256) hash="$(sha256sum "$f" | cut -d' ' -f1)" ;;
                esac
                printf ' %s %16s %s\n' "$hash" "$(stat -c%s "$f")" "$f"
            done
        done
    } > Release
fi

echo "[*] Repository metadata written to $OUT_DIR:"
ls -lh Packages Packages.gz Release
grep -c '^Package:' Packages | xargs echo "[*] Packages indexed:"
echo "[*] Unsigned test repo. sources.list line:"
echo "    deb [trusted=yes] https://github.com/J4K-iTeach/Terxo/releases/download/repo/ ./"
