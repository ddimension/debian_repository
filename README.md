# debian_repository

Signed **APT repository** for Debian, built by GitHub Actions and served from
GitHub Pages at
[ddimension.github.io/debian_repository](https://ddimension.github.io/debian_repository/).
Each top-level directory is one source package: its `debian/` directory, with
our patches in `debian/patches/`. The upstream sources are not in this repo;
`debian/watch` names them, and CI downloads (and verifies) them on every build.

## Packages

| Package | What | Dist | Upstream | Details |
|---|---|---|---|---|
| `asterisk` | Asterisk 22 LTS, Debian packaging plus our codec and dialplan patches (alaw16, GSM-EFR, EVS pass-through, `Dial` option `V()`) | trixie | [asterisk.org](https://downloads.asterisk.org/pub/telephony/asterisk/releases/) 22.x | [asterisk/README.md](asterisk/README.md) |
| `tvheadend` | tvheadend 4.3 with WebRTC (WHEP/WHIP), static ffmpeg (GPL v3), built in ddimension/tvheadend branch `whep` | trixie | imported release | [ddimension/tvheadend](https://github.com/ddimension/tvheadend) |
| `sesa`, `sesa-gui` | sesa: approval-based access for AI agents to Vaultwarden items (daemon + CLI with polkit policy and systemd user unit; desktop GUI) | trixie | imported release (pre-releases included) | [ddimension/sesa](https://github.com/ddimension/sesa) |

The list CI works from is [`.github/ci/packages`](.github/ci/packages)
(`<package> <dist>` per line); imported packages are in
[`.github/ci/imports`](.github/ci/imports).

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
| [`build.yml`](.github/workflows/build.yml) | push to `main`, pull request, by hand | builds the packages whose directory changed (all of them when `.github/` changed), in a `debian:<dist>` container; on `main` publishes to `gh-pages` |
| [`check-upstream.yml`](.github/workflows/check-upstream.yml) | daily 04:23 UTC, by hand | for every package with a `debian/watch`: is there a newer upstream release? If so, it rebases the patches and opens a pull request |
| [`import.yml`](.github/workflows/import.yml) | every 6 h, `repository_dispatch` `release-import`, by hand | publishes the `.deb`s of the latest release of each repository in `.github/ci/imports` |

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

**Upstream update ("rebase").** `.github/ci/check-upstream.sh` downloads the
new release (with its components, repacked as `debian/copyright` says), adds
a changelog entry `<upstream>-0~av1`, and pushes every patch with fuzz 0:

- all patches apply: a ready pull request `update/<pkg>-<version>`; patches
  that only applied with fuzz are refreshed in it. A build runs on the branch.
  **Merging it publishes the new version.**
- a patch does not apply: a **draft** pull request labelled `patch-conflict`
  whose description holds the rejects. Port the patch on that branch (see
  below), push, mark it ready, merge.

An existing branch `update/<pkg>-<version>` means that release is already
being handled; the check does nothing for it. Close the PR *and* delete the
branch to skip a release for good (next release gets its own branch).

**Porting a patch by hand** (in the build container or on any Debian box with
`devscripts quilt`):

```sh
. .github/ci/lib.sh
fetch_tarballs asterisk /tmp/tb "$(upstream_of "$(pkg_version asterisk)" | sed 's/+.*//')"
src=$(prepare_source asterisk /tmp/tb /tmp/src)
cd "$src"
export QUILT_PATCHES=debian/patches QUILT_PATCH_OPTS=--fuzz=0 \
       QUILT_REFRESH_ARGS="-p ab --no-timestamps --no-index"
quilt push -a          # stops at the broken patch
quilt push -f          # apply with rejects, fix the *.rej by hand
quilt refresh && quilt push -a
cp debian/patches/<patch> ~/debian_repository/asterisk/debian/patches/
```

**Build locally** exactly as CI does:

```sh
docker build -f .github/ci/Dockerfile --build-arg PKG=asterisk --build-arg DIST=trixie -t build-asterisk:trixie .
docker run --rm -u "$(id -u):$(id -g)" -e HOME=/tmp -v "$PWD:/repo" -w /repo \
    build-asterisk:trixie .github/ci/build-package.sh asterisk out/asterisk__trixie
```

## gh-pages

[`publish-pages.sh`](.github/ci/publish-pages.sh) is the only writer. It adds
the new build to `pool/<dist>/{main,debug}/<prefix>/<source>/`, keeps the
newest 3 versions per source package (`KEEP`), rebuilds the indexes of every
dist with `apt-ftparchive` and signs them (`InRelease`, `Release.gpg`). The
branch is a single orphan commit; pushes are compare-and-swap
(`--force-with-lease`) with retries, so parallel publishes cannot overwrite
each other. Other packages stay untouched when one is published.

Limits to keep in mind: GitHub Pages sites up to 1 GB, files up to 100 MB.
Asterisk is about 45 MB per version including debug symbols.

## Adding a package

1. `<pkg>/debian/` (e.g. from Debian's salsa repository), with a
   `debian/watch` in **format 4** (trixie's `uscan` does not read format 5)
   and `debian/upstream/signing-key.asc` where upstream signs releases.
2. Version `<upstream>-0~av1`, distribution = the target dist.
3. A line `<pkg> <dist>` in `.github/ci/packages`.
4. Push to `main`.

## Secrets and setup

| Secret | Content |
|---|---|
| `APT_SIGNING_KEY` | ASCII-armored OpenPGP private key without passphrase, used to sign the repository. Its public part is served as `ddimension-archive-keyring.gpg` and kept in [`keys/`](keys/) |

Settings → Pages: source "Deploy from a branch", `gh-pages`, `/ (root)`.
Settings → Actions → General: "Read and write permissions" and "Allow GitHub
Actions to create and approve pull requests" (for the update PRs).

## License

The packaging follows the licenses of the packages (`<pkg>/debian/copyright`).
