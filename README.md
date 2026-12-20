# Munshiji releases

Alpha builds of Munshiji, a local-first personal finance app. This repo holds only the install
scripts and the release binaries; the source is private for now.

## Install

macOS and Linux:

```sh
curl -fsSL https://raw.githubusercontent.com/schadokar/munshiji-releases/main/install.sh | sh
```

Windows (PowerShell), for both x64 and ARM PCs:

```powershell
irm https://raw.githubusercontent.com/schadokar/munshiji-releases/main/install.ps1 | iex
```

The script downloads the latest release for your system, checks its SHA-256 checksum and puts the
`munshiji` binary in `~/.local/bin` (Windows: `%LOCALAPPDATA%\Programs\munshiji`). No sudo, and it
never edits your shell profile; if that folder is not on your PATH it prints the line to add.
Run the same command again to upgrade. A specific version:
`curl -fsSL https://raw.githubusercontent.com/schadokar/munshiji-releases/main/install.sh | MUNSHIJI_VERSION=v0.1.0-alpha sh`

## Try it with sample data

```sh
munshiji demo
```

Open http://127.0.0.1:7071 and sign in as `demo` / `demo1234`. The demo uses its own database and
resets every time it starts; your real data is never opened.

## Use it

```sh
munshiji
```

Open http://127.0.0.1:7070 and create your login. Data lives in
`~/Library/Application Support/munshiji` (macOS), `~/.config/munshiji` (Linux) or
`%AppData%\munshiji` (Windows).

## Uninstall

Delete the binary (`~/.local/bin/munshiji`). Your data folder stays until you delete it.

## Feedback

This is an alpha: the database may need a wipe when the schema changes. Send feedback directly to
the author.
