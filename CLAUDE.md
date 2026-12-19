# debian_repository — guide for Claude

Signed APT repository on GitHub Pages (github.com/ddimension/debian_repository).
One top-level directory per source package (`<pkg>/debian/`), CI in
`.github/`. Reasoning and procedures are in `README.md`, package specifics in
`<pkg>/README.md`. Everything is English. Commit/push only when asked.

## Rules

- **Versions:** `<epoch>:<upstream>-0~avN`. A new upstream starts at `-0~av1`,
  a packaging-only change bumps `N` (`dch -v`). Distribution = the target dist
  from `.github/ci/packages`, never `unstable`.
- **Imports** (`.github/ci/imports`): binary packages from GitHub Releases of
  other repos, published by `import.yml`. They keep their own version (the
  exception to `-0~avN`); never rebuild or repackage them here.
- **Patches** live in `<pkg>/debian/patches/` with a DEP-3 header
  (Description, Author, Origin, Last-Update). Ours are numbered `99xx`.
  Every patch must apply with **fuzz 0** — CI refuses otherwise. Refresh with
  `QUILT_REFRESH_ARGS="-p ab --no-timestamps --no-index" quilt refresh`.
- **`debian/watch` stays format 4** — trixie's uscan cannot read format 5
  (Debian's salsa repos use 5; convert when importing).
- **Upstream updates** come as PRs from `check-upstream.yml` on branches
  `update/<pkg>-<version>`. Port a broken patch on that branch, never by
  pushing to main directly. Merging is the user's call.
- **`gh-pages` is written only by `.github/ci/publish-pages.sh`.** Do not
  commit to it by hand; it is a single orphan commit.
- **Never add non-distributable code.** In particular never build
  `codec_evs` (3GPP EVS reference code: not GPL-compatible, patented) — see
  `asterisk/README.md`. Check the license of anything new before adding it;
  this repository and its packages are public.
- Before pushing a CI change: `docker run --rm -v "$PWD:/repo:ro" -w /repo rhysd/actionlint`
  and shellcheck on `.github/ci/*.sh`.
- Test a package change with the local build command from `README.md`
  before pushing; the CI build of asterisk takes ~30–60 min.
