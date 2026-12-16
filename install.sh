#!/bin/sh
# Installs munshiji into ~/.local/bin (macOS and Linux). No sudo; never edits your shell profile.
#   MUNSHIJI_VERSION   release tag to install (default: the latest release)
#   MUNSHIJI_BASE_URL  where releases live (default: GitHub)
set -eu

BASE=${MUNSHIJI_BASE_URL:-https://github.com/schadokar/munshiji-releases/releases}
DEST=$HOME/.local/bin

die() { echo "munshiji install: $*" >&2; exit 1; }

# target <uname -s> <uname -m>: prints e.g. darwin_arm64, or fails.
target() {
	case "$1" in Darwin) os=darwin ;; Linux) os=linux ;; *) os= ;; esac
	case "$2" in x86_64 | amd64) arch=amd64 ;; arm64 | aarch64) arch=arm64 ;; *) arch= ;; esac
	if [ -z "$os" ] || [ -z "$arch" ]; then
		echo "unsupported system $1/$2; supported: darwin_arm64 darwin_amd64 linux_amd64 linux_arm64" >&2
		return 1
	fi
	echo "${os}_${arch}"
}

sha256() {
	if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1"; else shasum -a 256 "$1"; fi | cut -d' ' -f1
}

main() {
	tgt=$(target "$(uname -s)" "$(uname -m)") || exit 1

	ver=${MUNSHIJI_VERSION:-}
	if [ -z "$ver" ]; then
		# The latest release redirects to .../releases/tag/<version>.
		headers=$(curl -fsSI "$BASE/latest") || headers=
		ver=$(printf '%s\n' "$headers" | tr -d '\r' | sed -n 's/^[Ll]ocation: //p' | sed 's|.*/||')
		case "$ver" in v*) ;; *) die "could not find the latest version; set MUNSHIJI_VERSION (for example v1.0.0)" ;; esac
	fi

	name=munshiji_${ver}_${tgt}
	tmp=$(mktemp -d)
	new=$DEST/.munshiji.new.$$
	trap 'rm -rf "$tmp" "$new"' EXIT
	trap 'exit 1' INT TERM HUP

	echo "Downloading munshiji $ver ($tgt)"
	curl -fsSL -o "$tmp/$name.tar.gz" "$BASE/download/$ver/$name.tar.gz" || die "download failed: $BASE/download/$ver/$name.tar.gz"
	curl -fsSL -o "$tmp/checksums.txt" "$BASE/download/$ver/checksums.txt" || die "download failed: checksums.txt"

	want=$(grep " $name.tar.gz\$" "$tmp/checksums.txt" | cut -d' ' -f1)
	[ -n "$want" ] || die "no checksum listed for $name.tar.gz"
	[ "$(sha256 "$tmp/$name.tar.gz")" = "$want" ] || die "checksum mismatch for $name.tar.gz; nothing installed"

	tar -xzf "$tmp/$name.tar.gz" -C "$tmp"
	mkdir -p "$DEST"
	# Same directory, then rename: atomic, and safe while munshiji is running.
	cp "$tmp/$name/munshiji" "$new"
	chmod 755 "$new"
	mv -f "$new" "$DEST/munshiji"

	echo "Installed $("$DEST/munshiji" version | head -n 1)"
	echo "  at $DEST/munshiji"
	case ":$PATH:" in
	*":$DEST:"*) ;;
	*) echo "$DEST is not on your PATH. Add this line to your shell profile:"
	   echo "  export PATH=\"\$HOME/.local/bin:\$PATH\"" ;;
	esac
	echo "Run: munshiji"
}

# Tests source this file to call target() without installing.
[ -n "${MUNSHIJI_INSTALL_SOURCED:-}" ] || main
