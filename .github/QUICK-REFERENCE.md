# Quick Reference

The long version is [MAINTAINING.md](MAINTAINING.md).

## Common tasks

| I want to | Do |
|-----------|----|
| Build locally | `cd .github/bsys6 && TARGET=linux ARCH=x86_64 ./bsys6 prepare build package` |
| Pull the newest Firefox release | `gh workflow run misc-pull-upstream.yml`, then review the `sync` PR |
| Resolve an overlay conflict on the sync PR | Comment `@f3liz-bot resolve file=<overlay>` (`region=<n>` or `action=delete`) with the resolved text in a code block |
| Turn tree edits on a PR into overlays | Comment `@f3liz-bot patch` (`rm=a,b` to drop some) |
| Change an upstream file | Edit or add it under `.github/overlays/<same path>` |
| Ship binaries | Merge to `main`: Woodpecker builds linux/macOS aarch64, uploads to `dl.f3liz.casa`, releases `passed-<BuildID>` |
| Run a GitHub-hosted build | `gh workflow run bsys6-build.yml` (or `bsys6-daily-build.yml`, which also has PGO) |
| Clean Actions caches | `gh workflow run cleanup-large-caches.yml` |

## Schedules (UTC)

| Workflow | When |
|----------|------|
| `cleanup-large-caches.yml` | daily 02:00 |
| `misc-pull-upstream.yml` | daily 11:40 |
| `bsys6-daily-build.yml` | Sunday 00:00, and on push to `main` |
| `.woodpecker/build.yml` | on push to `main`/`ci-box`, and its cron |

## Where the versions are

| What | Where |
|------|-------|
| Gecko version | `browser/config/version.txt` |
| Upstream commit the overlays were merged against | `.github/overlays/UPSTREAM_BASE` |
| Rust | the tree's `MINIMUM_RUST_VERSION`, pinned by `bsys6/src/utils/rustup_target.sh` |

## Artifacts

- `noraneko-<target>-<arch>-moz-artifact.{tar.xz,zip}`: the browser
- `<target>-<arch>-application-ini.zip`, `<target>-<arch>-dist-host.zip`: update tooling
- `SHA256SUMS` on every GitHub Release

## Resources

Linking libxul peaks at 20–30 GB of memory. A cold build takes hours; warm
sccache brings it down a lot.
