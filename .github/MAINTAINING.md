# Maintaining noraneko-runtime

The Firefox runtime under Noraneko: upstream Firefox (release tags), a small set of
overlays on top, branding, and the build/CI that turns it into the binaries
`noraneko` downloads.

What is here today (checked against the tree on 2026-12-21). For the short
version, see [QUICK-REFERENCE.md](QUICK-REFERENCE.md); for visitors, [README.md](README.md).

## Where things are

| Path | What it holds |
|------|---------------|
| `overlays/` | Whole-file copies that replace upstream files at build time. `UPSTREAM_BASE` is the upstream commit they were last merged against |
| `bsys6/` | The build system (shell, adapted from LibreWolf's bsys6): `prepare → bootstrap → source → build → package`, plus `release` |
| `../.woodpecker/` | The CI that builds the binaries people actually get (noraneko-ci box, linux + macOS aarch64) |
| `workflows/` | GitHub Actions: upstream sync, the overlay bots, cache cleanup, and the GitHub-hosted bsys6 builds |
| `assets/` | Branding, installer and config files |
| `patches/` | Old `.patch` files (`dev/`, `packaging/`). Not applied by bsys6 today, see below |
| `scripts/` | `firefox-profileserver/` (PGO) and the one-time `migrate-patches-to-overlays.sh` |

`/noraneko/` at the repository root is reserved: the upstream sync excludes it, so
anything placed there survives every sync. It is empty for now.

## Overlays, not patches

Changes to upstream files live as full files under `overlays/`, at the same path
they have upstream. `bsys6/src/build.sh` copies every file over the source tree
before building.

When upstream moves, `misc-pull-upstream.yml` does a 3-way merge of each overlay
between `UPSTREAM_BASE`, the new upstream and our copy. Conflicts are posted on the
sync PR, and resolved with a PR comment:

- `@f3liz-bot resolve file=<overlay path>` with the whole resolved file in a fenced code block
- `@f3liz-bot resolve file=<overlay path> region=<n>` with only that conflict region in the block
- `@f3liz-bot resolve file=<overlay path> action=delete` to drop the overlay

To turn edits made directly in the tree into overlays on a PR, comment
`@f3liz-bot patch` (`@f3liz-bot patch rm=file1,file2` drops overlays).

`build.sh` still applies `*.patch` placed directly in `.github/patches/`, as a
fallback. There are none; the files in `patches/dev/` and `patches/packaging/` sit
in subdirectories and are not applied.

## Workflows

| Where | File | Runs on | Does |
|-------|------|---------|------|
| Woodpecker | `.woodpecker/build.yml` | push to `main`/`ci-box`, cron, manual | bsys6 `prepare build package` for linux-aarch64 and macos-aarch64 on the noraneko-ci box, then uploads to B2 `artifacts/<sha10>/`. On `main` it also moves `artifacts/latest/<target>-<arch>`, which `dl.f3liz.casa/noraneko-runtime/latest/<target>` follows |
| Woodpecker | `.woodpecker/release.yml` | after build | `bsys6 release`: GitHub Release `passed-<BuildID>` (prerelease unless linux x86_64/aarch64 and windows are all there) |
| GitHub | `misc-pull-upstream.yml` | daily 11:40 UTC, manual | Syncs the latest `FIREFOX_*_RELEASE` tag (rsync, keeps `.github/`, `/noraneko/`, `.woodpecker/`), 3-way merges overlays, opens or updates the sync PR |
| GitHub | `overlay-resolve-conflict.yml` | PR comment `@f3liz-bot resolve` | Applies a conflict resolution to an overlay |
| GitHub | `autodiff-per-file-pr.yml` | PR comment `@f3liz-bot patch` | Turns source edits on a PR into overlays |
| GitHub | `runtime-build.yml` | push to `main` (not docs or `.woodpecker/`), manual | bsys6 for linux and macos aarch64 on GitHub's arm runners (macOS SDK from the `xcode-27` runner), uploaded as Actions artifacts. Both are built with PGO. Does not move `dl.f3liz.casa`'s latest |
| GitHub | `bsys6-daily-build.yml` | push to `main`, weekly Sunday 00:00 UTC, manual | GitHub-hosted bsys6 builds (linux, windows, macOS) with optional PGO |
| GitHub | `bsys6-build.yml` | manual | One bsys6 build with chosen inputs |
| GitHub | `cleanup-large-caches.yml` | daily 02:00 UTC, manual | Removes large Actions caches |

`noraneko` takes its runtime from `dl.f3liz.casa` first, then from GitHub
Releases (see `tools/lib/initializer.rb` there).

## Building by hand

```sh
cd .github/bsys6
./bsys6 help
TARGET=linux ARCH=x86_64 ./bsys6 prepare build package
```

`bsys6/README.md` lists the commands and environment variables. Rust is pinned to
the tree's own `MINIMUM_RUST_VERSION` (`python/mozboot/mozboot/util.py`) by
`bsys6/src/utils/rustup_target.sh`; `RUST_VERSION` overrides it. Linking libxul
peaks at 20–30 GB of memory.

## Versions

The Gecko version is `browser/config/version.txt` at the root of this tree; the
upstream commit is `overlays/UPSTREAM_BASE`.
