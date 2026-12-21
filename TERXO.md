# Terxo V0.1

**Terxo — Terminal, upgraded.**

Terxo is a modified fork of the open-source Termux Android terminal,
built the proper side-by-side way:

- App name: **Terxo**
- Package name: **`com.j4k.terxo`** (installs beside the original Termux;
  your existing Termux files are not touched)
- Icon: Bold T Cursor (white T + green cursor on forest green)
- Version: **0.1.0**
- Architecture: **aarch64** (most modern Android phones)
- Preinstalled tools: git, python, openssh, nano, curl, wget, zip,
  unzip, proot-distro, tree
- Helper command: `terxo doctor`, `terxo tools`, `terxo setup`,
  `terxo backup`, `terxo restore`, `terxo clean`, `terxo help`

This repository is a fork of
[robertkirkman/termux-generator](https://github.com/robertkirkman/termux-generator)
(pinned at commit `4e0dda0`), which builds Termux from source with a
changed package name and a rebuilt bootstrap for the new prefix.
Terxo branding lives in `plugins/terxo/`, `branding/`, and
`scripts/apply-terxo-branding.sh`.

## Build the APK (GitHub Actions)

1. Create a new GitHub repository, for example `J4K-iTeach/Terxo`.
2. Upload everything in this folder to that repository
   (including the hidden `.github` folder).
3. Open the repository's **Actions** tab and enable workflows if asked.
4. Click **Build Terxo V0.1**, then **Run workflow**. The defaults are
   already set: package `com.j4k.terxo`, aarch64, Terxo plugin,
   preinstalled tools, add-on apps disabled for a faster V0.1 build.
5. Wait for the build. Compiling the bootstrap packages from source is
   slow — plan for roughly 1–3 hours.
6. Download the **Termux APKs or bootstraps** artifact from the finished
   run and install the `com.j4k.terxo` APK on your phone.

## First test checklist

1. Terxo installs **beside** the original Termux (both icons visible).
2. Terxo opens to the Terxo welcome message, not the Termux one.
3. `terxo doctor` shows the `com.j4k.terxo` prefix and installed tools.
4. `git --version`, `python3 --version`, `nano --version` work.
5. Extra-keys row is visible (restart Terxo once if needed).
6. `terxo backup` creates a backup file.

## Known V0.1 limitations (honest list)

- **No package repository yet.** Official Termux packages are built for
  `com.termux` and must not be installed into Terxo, so `pkg` is
  disabled in V0.1 and tools are preinstalled in the bootstrap instead.
  A Terxo apt repository with rebuilt packages is the next phase;
  `terxo update` explains this instead of breaking the install.
- **Debug-signed APK.** Each GitHub Actions build uses a fresh debug
  key, so a future Terxo build may not install over this one. Use
  `terxo backup` before reinstalling. A permanent release signing key
  (stored as a GitHub secret) is planned before public release.
- **No add-on apps yet** (API, Boot, Widget, Styling, GUI, X11 are
  disabled in V0.1 to keep the first build fast and testable).
- **aarch64 only** in V0.1.

## License

Terxo is based on Termux, which is free and open-source software
(GPL-3.0-only, with some Apache-2.0 parts). Terxo keeps the same
license and credits the Termux project. Do not report Terxo issues to
the upstream Termux project.

## Build log

- Build #1: failed in ~1m (malformed MOTD patch hunk count; fixed).
- Build #2: failed after ~1h15m — `pixman-0.46.4.tar.gz` download from
  cairographics.org timed out repeatedly while building `git`
  (transient network failure, not a code error). Build #3 is a retry.
- Build #3: failed after ~1h22m (suspected same pixman timeout).
- Fix: `pixman-mirror.patch` downloads pixman from the official
  x.org mirror instead of cairographics.org (same file, same
  SHA256, verified locally). Build #4 uses this fix.

- Build #4 (run 50621713943, 2026-12-20 7:54-9:28 PM Manila) failed after
  ~1h34m: pixman downloaded fine, but building openssh died downloading
  krb5-1.22.1.tar.gz from web.mit.edu (repeated curl timeouts). Fix:
  apply-terxo-branding.sh now seds flaky download hosts to official
  mirrors before bootstrap build (cairographics.org -> www.x.org for
  pixman, web.mit.edu/kerberos -> kerberos.org for krb5; same files,
  package checksums still verify). Sed instead of patch so upstream
  URL wording changes cannot silently break it.
- Build #5 (run 50632156975, 2026-12-20 9:36-11:03 PM Manila) failed after
  ~1h27m building apt: gawk-5.4.2.tar.xz download from mirrors.kernel.org
  timed out. Fix: branding script now rewrites all
  mirrors.kernel.org/gnu URLs to ftp.gnu.org/gnu before bootstrap build.
- Build #6 (run 50642686405, 2026-12-20 11:16-11:51 PM Manila) failed after
  ~34m building termux-am (dependency of apt): Maven Central returned
  HTTP 429 rate-limit for 50 Gradle artifacts. 67 packages built fine
  before it, including gawk (GNU mirror fix worked). Fix: branding script
  rewrites mavenCentral() to Google's Maven Central mirror
  (maven-central.storage-download.googleapis.com) in termux-am source and
  the Terxo app gradle files, and prdownloads.sourceforge.net to
  downloads.sourceforge.net.
- Terxo command suite expanded: terxo setup-storage / terxo-setup-storage,
  terxo info / terxo-info, terxo open / terxo-open,
  terxo reload-settings / terxo-reload-settings, terxo-doctor, terxo-backup
  (symlinks installed on first shell start), replacing termux-* names.
- Build #8 fixes from first phone test: V0.1 (BETA) labeling, icon shrunk
  into adaptive safe zone (T was cropped), terox-* aliases added,
  termux-setup-package-manager restored (py3compile postinst errors).
- Build #8 failed: pixman download timed out from www.x.org. Build #9:
  pixman from deb.debian.org (same file, SHA256 verified identical),
  terxo-* aliases for every termux-* command, more preinstalled
  packages (vim, tmux, htop, jq, file, rsync, make).
- Build #9 also: all termux-* commands renamed to terxo-* (no termux-
  names left), forest-green theme matching logo (terminal colors +
  settings primary), Donate (Coming Soon), Terxo plugin names,
  formal welcome by J4K iTeach.
- Build #9: bootstrap completed (pixman Debian mirror worked), failed at
  app resource linking: raw hex in themes.xml. Build #10 uses
  @color/terxo_primary references.
- Build #10: pixman patch rewrote URL to x.org before branding sed, so
  Debian sed missed it; x.org timed out. Build #11 sed covers both hosts.
- Build #11: dash download from git.kernel.org empty (checksum fail).
  Build #12 uses author site gondor.apana.org.au verified sha256.
