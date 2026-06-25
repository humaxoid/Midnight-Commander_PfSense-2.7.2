# Midnight Commander for pfSense 2.7.2

Scripts for the correct installation, Russian localization and complete removal
of the **GNU Midnight Commander (mc)** file manager on **pfSense 2.7.2**
(based on FreeBSD 14.0).

`mc` is not in the pfSense repositories — it lives only in the FreeBSD
repository, which is disabled on pfSense by default. Enabling it by hand has two
non-obvious traps: the root shell is **tcsh** (so the binary is invisible until
`rehash`), and **`pkg` silently upgrades itself** to the FreeBSD version during
the install, which breaks the pfSense package manager and firmware updates.

These scripts enable the FreeBSD repository only for the duration of the install,
disable it right away, and **automatically roll `pkg` back** to the stock pfSense
version.

## Documentation

- 🇬🇧 **English:** [en/README.en.md](en/README.en.md)
- 🇷🇺 **Русский:** [ru/README.ru.md](ru/README.ru.md)

## Contents

| Folder | Language of output and comments |
|--------|---------------------------------|
| [`en/`](en/) | English |
| [`ru/`](ru/) | Russian |

Each folder contains the same three scripts:

| Script | Purpose |
|--------|---------|
| `install-mc.sh`   | Install mc from the FreeBSD 14 repo, with automatic `pkg` rollback |
| `mc-russian.sh`   | Russian localization: an `mcru` wrapper using locale `ru_RU.UTF-8` |
| `uninstall-mc.sh` | Complete removal of mc, its dependencies and install traces (`-n` = dry-run) |

## Quick start

Copy the scripts to pfSense (e.g. via SFTP into `/root/`, in **binary** mode to
preserve LF line endings) and run them **as root**:

```sh
sh install-mc.sh        # install
rehash                  # tcsh: make the mc command visible
sh mc-russian.sh        # optional: Russian interface -> command `mcru`
sh uninstall-mc.sh -n   # preview removal (dry-run)
sh uninstall-mc.sh      # remove everything
```

## Warnings

- **Never run `pkg upgrade`** on pfSense — it replaces `pkg` and system libraries
  with FreeBSD versions and breaks the firewall. Update only via the web UI
  (**System → Update**) or the console menu.
- After a **pfSense firmware upgrade**, `mc` and its dependencies are gone —
  reinstall with `install-mc.sh`.
- `mc` does **not** appear in the web Package Manager — that page only handles
  `pfSense-pkg-*` packages. Remove it with `uninstall-mc.sh`.

## License

Released under the [MIT License](LICENSE).
