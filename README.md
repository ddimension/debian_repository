# debian_repository

Signed **APT repository** for Debian, served from GitHub Pages at
[ddimension.github.io/debian_repository](https://ddimension.github.io/debian_repository/).
Nothing is built here: every package is built in its own repository and
attached to a GitHub Release there; `import.yml` publishes it here, signed.

## Packages

| Package | What | Dist | Upstream | Details |
|---|---|---|---|---|
| `asterisk` | Asterisk 22 LTS, Debian packaging plus our codec and dialplan patches (alaw16, GSM-EFR, EVS pass-through, `Dial` option `V()`) | trixie | imported release (bundle: binary + source packages) | [ddimension/asterisk-debian](https://github.com/ddimension/asterisk-debian) |
| `tvheadend` | tvheadend 4.3 with WebRTC (WHEP/WHIP), static ffmpeg (GPL v3), built in ddimension/tvheadend branch `whep` | trixie | imported release | [ddimension/tvheadend](https://github.com/ddimension/tvheadend) |
| `sesa`, `sesa-gui` | sesa: approval-based access for AI agents to Vaultwarden items (daemon + CLI with polkit policy and systemd user unit; desktop GUI) | trixie | imported release (pre-releases included) | [ddimension/sesa](https://github.com/ddimension/sesa) |
| `rsim-card` | the card-reader helper of wwand-rsim (PC/SC, Phoenix/Smartmouse, WB Smartmouse USB, AT, Bluetooth SAP, osmo-remsim) with its JSON line protocol: a SIM source for an IMS UE without a modem | trixie | imported release (bundle: binary + source packages) | [ddimension/wwand-rsim](https://github.com/ddimension/wwand-rsim) |
| `amtctl` | ipmitool-style client for Intel AMT (local via /dev/mei0 or over the network: power/boot, SOL, IDE-R/USB-R, KVM proxy); static Go binary, amd64/arm64/i386 | trixie | imported release | [ddimension/intel-amt](https://github.com/ddimension/intel-amt) |
| `asterisk-ims`, `ims-netd`, `strongswan-ims-plugins` | asterisk-ims: a SIM's number as an Asterisk line over VoWiFi, the SIM in a wwand router or a card reader (asterisk-ims: the PJSIP module res_pjsip_ims, for the `asterisk` package above; ims-netd: SIM access over wwand.simauth or rsim-card, ePDG tunnel via charon/vici, a netns per line, IMS sec-agree; charon plugins ext-aka, epdg-idr, ims-pcscf built against Debian's strongSwan) | trixie | imported release (bundle: binary + source packages) | [ddimension/asterisk-ims](https://github.com/ddimension/asterisk-ims) |
| `snapserver`, `snapclient` | Snapcast multiroom audio with Multipath TCP (MPTCP) for the audio stream (server option `[tcp-streaming] mptcp = true`, client `--mptcp`; off by default) and snapweb; snapshots of the fork's branch `feature/mptcp` (snapcast/snapcast#1552), amd64/arm64. Versions `<release>+git<commit time>.<sha>-0~av1` | trixie | imported release (bundle: binary + source packages) | [ddimension/snapcast](https://github.com/ddimension/snapcast) |
| `hp-sensor`, `hp-enforcer`, `hp-band` | honeypot-autoban: decoy TCP ports (hp-sensor), a central ban service with allowlist and metrics (hp-band), and the enforcer that drops the banned sources in nftables on every firewall (hp-enforcer); amd64/arm64. Not enabled until configured | trixie | imported release (bundle: binary + source packages) | [ddimension/honeypot-autoban](https://github.com/ddimension/honeypot-autoban) |

All packages are imported from GitHub Releases of their own repositories;
the list is [`.github/ci/imports`](.github/ci/imports).

## Use the repository

```sh
sudo curl -fsSLo /usr/share/keyrings/ddimension-archive-keyring.gpg \
    https://ddimension.github.io/debian_repository/ddimension-archive-keyring.gpg
sudo tee /etc/apt/sources.list.d/ddimension.sources <<EOF
Types: deb deb-src
URIs: https://ddimension.github.io/debian_repository
Suites: trixie
Components: main
Signed-By: /usr/share/keyrings/ddimension-archive-keyring.gpg
EOF
sudo apt update
```

- `debug` as an additional component brings the `-dbgsym` packages.
- Our versions end in `-0~avN`. They sort *below* a Debian upload of the same
  upstream version (`-1`), so Debian would win if it ever shipped the same
  version. To always prefer this repository, pin it:

  ```
  # /etc/apt/preferences.d/ddimension.pref
  Package: *
  Pin: release o=ddimension
  Pin-Priority: 900
  ```

- Exception: imported packages keep their own version (tvheadend:
  `4.3-<build>~g<commit>~trixie`).

## How it works

| Workflow | When | Does |
|---|---|---|
| [`import.yml`](.github/workflows/import.yml) | `repository_dispatch` `release-import` (sent by the source repository after a release), by hand | publishes the `.deb`s of the latest release of each repository in `.github/ci/imports` |

**Imported packages.** Some packages are built elsewhere and attached to a
GitHub Release there. [`import-release.sh`](.github/ci/import-release.sh)
downloads the `*.deb` assets of the latest release into
`artifacts/<package>__<dist>/` unless the pool already has exactly those
files (name and size), and `publish-pages.sh` publishes them like a build
(binary only, no `Sources` entry). Their version is the one the other
repository built. A line `<owner/repo> <dist> <package> [options]` in
`.github/ci/imports` adds one (option `prerelease`: the newest release
including pre-releases; a release with a `SHA256SUMS` asset must match it); the source repository can trigger an import
with a `repository_dispatch` of type `release-import` (optional
`client_payload.repo`), which needs a token with access to this repository.

Option **`bundle`** is for packages that also publish their source package
(`deb-src`): the release carries a single asset `<package>__<dist>.tar` with
the directory `<package>__<dist>/` holding `.deb`, `.dsc`, `.debian.tar.*`
and the orig tarballs (GitHub would rename `~` and `+` in individual asset
names). It is unpacked and compared by its `.deb`s like any other import.
ddimension/asterisk-debian releases that way; its CI (build, daily upstream
check with patch rebase, release) is the template for packages built from a
`debian/` directory.

## gh-pages

[`publish-pages.sh`](.github/ci/publish-pages.sh) is the only writer. It adds
the new build to `pool/<dist>/{main,debug}/<prefix>/<source>/`, keeps the
newest 3 versions per source package (`KEEP`), rebuilds the indexes of every
dist with `apt-ftparchive` and signs them (`InRelease`, `Release.gpg`). The
branch is a single orphan commit; pushes are compare-and-swap
(`--force-with-lease`) with retries, so parallel publishes cannot overwrite
each other. Other packages stay untouched when one is published.

A version that must go before that (e.g. a security hole) gets a line in
[`.github/ci/withdrawn`](.github/ci/withdrawn); then run `import.yml` with
`republish`.

Limits to keep in mind: GitHub Pages sites up to 1 GB, files up to 100 MB.
Asterisk is about 45 MB per version including debug symbols.

## Adding a package

1. The package gets its own repository that builds it and attaches the
   result to a GitHub Release: either the `.deb`s as assets (plus an optional
   `SHA256SUMS`), or, for a Debian source package, a `bundle` as
   ddimension/asterisk-debian does (copy its `.github/`).
2. A line `<owner/repo> <dist> <package> [options]` in `.github/ci/imports`.
3. Required: a fine-grained token with *Contents: write* on this repository
   only, as a secret in the source repository (`DEBIAN_REPOSITORY_TOKEN` in
   the asterisk-debian template), which sends a `repository_dispatch` of type
   `release-import` after each release. There is no scheduled import: without
   the token a release is published only when `import.yml` is run by hand.

## Secrets and setup

| Secret | Content |
|---|---|
| `APT_SIGNING_KEY` | ASCII-armored OpenPGP private key without passphrase, used to sign the repository. Its public part is served as `ddimension-archive-keyring.gpg` and kept in [`keys/`](keys/) |

Settings → Pages: source "Deploy from a branch", `gh-pages`, `/ (root)`.
Settings → Actions → General: "Read and write permissions".

## License

The packaging follows the licenses of the packages (`<pkg>/debian/copyright`).
