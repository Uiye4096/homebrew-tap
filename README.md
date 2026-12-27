# homebrew-tap

Homebrew tap for [Uiye4096](https://github.com/Uiye4096) tools.

## icost-cli

Local iCost 4.7.x / 4.8.x ledger CLI for macOS on Apple Silicon: read-only queries
across all 25 Realm tables plus controlled, single-transaction writes with backup and
read-back verification. Source and documentation live in
[Uiye4096/icost-cli](https://github.com/Uiye4096/icost-cli).

### Install

```sh
brew install Uiye4096/tap/icost-cli
```

On Homebrew versions that require explicit trust for third-party taps, confirm
the trust prompt or run `brew trust Uiye4096/tap` first.

### Requirements

- macOS on Apple Silicon (`arm64`)
- [iCost](https://apps.apple.com/app/id1490971901) 4.7.x (Realm schema `25101000101`) or 4.8.x (schema `26081900101`) installed and signed in
- Node.js and Python 3.13 are installed automatically as Homebrew dependencies

### Verify

```sh
icost doctor --json
```

### Upgrade

```sh
icost update --check   # check for a newer release without installing
icost update           # upgrade via brew update && brew upgrade Uiye4096/tap/icost-cli
```

If `icost doctor --json` reports `APP_VERSION_UNSUPPORTED` or `SCHEMA_UNSUPPORTED`,
run `icost update` first. If you are already on the latest version, please open an
[issue](https://github.com/Uiye4096/icost-cli/issues) with your iCost version and
the full `icost doctor --json` output so compatibility can be added.

The native Realm writer (`icost-realm-writer`, macOS ARM64) is bundled from the
matching [GitHub Release](https://github.com/Uiye4096/icost-cli/releases).

### License

icost-cli is distributed under the MITNC-1.0 (MIT + No Claude) license.
See [LICENSE](LICENSE) for the full text.
