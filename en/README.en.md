# Midnight Commander for pfSense 2.7.2

Scripts for the correct installation, Russian localization and complete removal
of the **GNU Midnight Commander (mc)** file manager on pfSense 2.7.2
(based on FreeBSD 14.0).

> 🇷🇺 Русская версия: [README.ru.md](../ru/README.ru.md)

## Why scripts are needed

The `mc` package is not in the pfSense repositories — it lives only in the
FreeBSD repository, which is disabled on pfSense by default. Enabling it by hand
runs into two non-obvious traps:

1. **The root shell is tcsh, not sh.** Multi-line commands fall apart, and after
   installing the binary `mc` is not visible until you run `rehash`.
2. **`pkg` upgrades itself** to the FreeBSD version (`1.20.8` → `2.6.x`) during
   `pkg install`. The new `pkg` breaks pfSense's repository handling — the web
   Package Manager and firmware updates stop working.

The install script enables the FreeBSD repository only for the duration of the
install, disables it immediately afterwards, and **automatically rolls `pkg`
back** to the stock pfSense version.

## Contents

| File | Purpose |
|------|---------|
| `install-mc.sh`   | Install mc from the FreeBSD 14 repo with automatic pkg rollback |
| `mc-russian.sh`   | Russian localization: an `mcru` wrapper using locale `ru_RU.UTF-8` |
| `uninstall-mc.sh` | Complete removal of mc, its dependencies and install traces |

## Usage

Copy the files to pfSense (e.g. via SFTP into `/root/`) and run them from the
shell (console menu → `8) Shell`, or over SSH) **as root**.

> ⚠️ The scripts must use UNIX line endings (LF). Copying through Windows editors
> can convert them to CRLF, in which case `sh` fails with `/bin/sh^M`. Transfer
> the files in binary mode or save them with LF endings.

### 1. Installation

```sh
sh install-mc.sh
```

After installation, run `rehash` in tcsh so the `mc` command becomes visible:

```sh
rehash
mc
```

### 2. Russian localization (optional)

```sh
sh mc-russian.sh
rehash
mcru          # launch mc with a Russian interface
```

`mcru` is a wrapper that launches `mc` with the `ru_RU.UTF-8` locale. The plain
`mc` keeps the system locale. For a one-off in the current session you can also:

```sh
setenv LANG ru_RU.UTF-8
mc
```

Your terminal / SSH client (PuTTY, etc.) must run in **UTF-8** encoding.

### 3. Removal

First you can preview what will be removed without touching anything:

```sh
sh uninstall-mc.sh -n      # dry-run
```

Then perform the real removal of mc, its dependencies, the `mcru` wrapper and
config files:

```sh
sh uninstall-mc.sh
rehash
```

## Important warnings

- **Never run `pkg upgrade`** on pfSense. It will again replace `pkg` and system
  libraries with FreeBSD versions and break the firewall. Do stock updates only
  via the web UI (**System → Update**) or the console menu (option 13).
- **After a pfSense firmware upgrade** the `mc` package and its dependencies are
  gone — reinstall with `install-mc.sh`.
- **`mc` does not appear in the web Package Manager (System → Package Manager)** —
  and that is expected. That page only handles `pfSense-pkg-*` wrapper packages
  from the pfSense repo; it deliberately ignores the base FreeBSD `mc` package.
  Removal is done with `uninstall-mc.sh`, which uses the same mechanism the web
  manager does under the hood.

## What gets installed

`mc` pulls in ~28 dependencies (`freetype2`, `fontconfig`, `tcl86`, `libslang2`,
`png`, etc.) from the FreeBSD repository. They are all marked as "automatic" and
are fully removed by `pkg autoremove` during uninstall (handled by
`uninstall-mc.sh`).
