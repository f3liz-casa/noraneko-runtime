# Noraneko Runtime

The Firefox-based runtime for [Noraneko](https://github.com/f3liz-casa/noraneko).  
[Noraneko](https://github.com/f3liz-casa/noraneko) で使う、Firefox ベースのランタイムです。

> [!WARNING]
> Experimental. These are not installers.  
> 実験中です。配布しているのは、インストーラーではありません。

## Where to go / 行き先

| You want to… | Go to |
|---|---|
| Try Noraneko / 使ってみる | [noraneko → Try it](https://github.com/f3liz-casa/noraneko#try-it) |
| Get the built files / ビルド済みファイル | [Releases](https://github.com/f3liz-casa/noraneko-runtime/releases) |
| Build it yourself / 自分でビルドする | [bsys6](bsys6/README.md) |

Current runtimes are for macOS arm64 and Linux aarch64.  
x86_64 and Windows have no current runtime yet.

## Build

```bash
cd .github/bsys6
TARGET=linux ARCH=x86_64 ./bsys6 prepare build package
```

## Contributing

This repository is the Firefox source plus Noraneko's changes.  
**Put your changes under `.github/`.** Syncing with upstream overwrites the rest (except `.git`, `.gitmodules` and `noraneko/`).

| In `.github/` | What it holds |
|---|---|
| `bsys6/` | build system |
| `overlays/`, `patches/` | changes to Firefox |
| `scripts/`, `assets/` | helper scripts, branding |
| `workflows/` | build and upstream sync |

How the overlays, CI and releases fit together: [MAINTAINING.md](MAINTAINING.md) ([quick reference](QUICK-REFERENCE.md)).

## License

Noraneko sources: [MPL 2.0](LICENSE). Firefox sources: [LICENSE](../LICENSE).
