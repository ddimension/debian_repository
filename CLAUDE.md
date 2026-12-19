# debian_repository — guide for Claude

Signed APT repository on GitHub Pages (github.com/ddimension/debian_repository).
Nothing is built here: `import.yml` publishes the GitHub Releases of the
repositories in `.github/ci/imports` (tvheadend, sesa, asterisk-debian, …).
Reasoning and procedures are in `README.md`. Everything is English.
Commit/push only when asked.

## Rules

- **Imports** (`.github/ci/imports`): packages keep the version their own
  repository built; never rebuild or repackage them here. A package change
  belongs in its repository (e.g. Asterisk: ddimension/asterisk-debian).
- Option `bundle`: the release asset `<package>__<dist>.tar` holds
  `<package>__<dist>/` with `.deb`, `.dsc` and tarballs (source package
  included). Plain imports take the `.deb` assets.
- **`gh-pages` is written only by `.github/ci/publish-pages.sh`.** Do not
  commit to it by hand; it is a single orphan commit.
- **Never publish non-distributable code.** In particular no `codec_evs`
  (3GPP EVS reference code: not GPL-compatible, patented). Check the license
  of anything new; this repository and its packages are public.
- The signing key's private part is the secret `APT_SIGNING_KEY` (backup in
  Vaultwarden, "debian_repository APT signing key"), public part in `keys/`.
- Before pushing a CI change: `docker run --rm -v "$PWD:/repo:ro" -w /repo rhysd/actionlint`
  and shellcheck on `.github/ci/*.sh`.
