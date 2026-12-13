#!/bin/sh
# Installs or updates the Tamery CLI: curl -fsSL https://tamery.app/cli/install.sh | sh
# TAMERY_VERSION=1.2.0 installs that version instead of the latest.
set -eu

INSTALL_DIR="$HOME/.tamery/bin"

fail() {
  printf 'Tamery install failed: %s\n' "$1" >&2
  exit 1
}

# Sets `command_name`: `tamery` when it is already on PATH, else its full path, so the next step works without a new terminal.
add_to_path() {
  case ":$PATH:" in
    *":$INSTALL_DIR:"*)
      command_name=tamery
      return
      ;;
  esac
  command_name="$INSTALL_DIR/tamery"
  line="export PATH=\"\$HOME/.tamery/bin:\$PATH\""
  case "$(basename "${SHELL:-sh}")" in
    zsh) rc="${ZDOTDIR:-$HOME}/.zshrc" ;;
    bash)
      rc="$HOME/.bashrc"
      if [ "$os" = darwin ]; then rc="$HOME/.bash_profile"; fi
      ;;
    fish)
      rc="$HOME/.config/fish/config.fish"
      line="fish_add_path \"\$HOME/.tamery/bin\""
      ;;
    *) rc="$HOME/.profile" ;;
  esac
  if ! grep -qs '.tamery/bin' "$rc"; then
    mkdir -p "$(dirname "$rc")"
    printf '\n# Tamery CLI\n%s\n' "$line" >>"$rc"
    printf 'Added %s to PATH in %s for new terminals.\n' "$INSTALL_DIR" "$rc"
  fi
}

main() {
  command -v curl >/dev/null 2>&1 || fail "curl is needed."

  case "$(uname -s)" in
    Darwin) os=darwin ;;
    Linux) os=linux ;;
    *) fail "$(uname -s) is not supported. On Windows, run in PowerShell: irm https://tamery.app/cli/install.ps1 | iex" ;;
  esac
  case "$(uname -m)" in
    arm64 | aarch64) cpu=arm64 ;;
    x86_64 | amd64) cpu=x64 ;;
    *) fail "the $(uname -m) CPU is not supported." ;;
  esac
  # A shell running under Rosetta reports x86_64 on Apple silicon.
  if [ "$os" = darwin ] && [ "$cpu" = x64 ] && [ "$(sysctl -n sysctl.proc_translated 2>/dev/null)" = 1 ]; then
    cpu=arm64
  fi
  target="$os-$cpu"
  if [ "$os" = linux ] && { ls /lib/ld-musl-* >/dev/null 2>&1 || ldd --version 2>&1 | grep -qi musl; }; then
    target="$target-musl"
  fi

  version="${TAMERY_VERSION:-}"
  if [ -z "$version" ]; then
    version=$(curl -fsSL https://registry.npmjs.org/-/package/tamery/dist-tags | sed -n 's/.*"latest": *"\([^"]*\)".*/\1/p')
  fi
  [ -n "$version" ] || fail "could not look up the latest version. Check your connection, or set TAMERY_VERSION."
  # The version lands in the registry URLs: a `..` in it would fetch another package.
  printf '%s' "$version" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$' ||
    fail "$version is not a version number."

  package="@tamery/cli-$target"
  url="https://registry.npmjs.org/$package"
  tarball="$url/-/cli-$target-$version.tgz"

  mkdir -p "$INSTALL_DIR"
  # Inside the install folder, so the final mv is a rename that a running machine doesn't block.
  tmp=$(mktemp -d "$INSTALL_DIR/.install.XXXXXX")
  trap 'rm -rf "$tmp"' EXIT

  printf 'Downloading Tamery CLI %s for %s\n' "$version" "$target"
  manifest=$(curl -fsSL "$url/$version") ||
    fail "could not look up $package@$version. Is $version a released version?"
  integrity=$(printf '%s' "$manifest" | sed -n 's/.*"integrity": *"sha512-\([^"]*\)".*/\1/p')
  [ -n "$integrity" ] || fail "$package@$version has no checksum on npm."
  curl -fL --progress-bar -o "$tmp/package.tgz" "$tarball" ||
    fail "could not download $tarball. Is $version a released version?"

  # WARN(engine): npm keeps a base64 sha512, while sha512sum and shasum print hex; macOS before 13 decodes with -D only.
  expected=$({ printf '%s' "$integrity" | base64 -d 2>/dev/null || printf '%s' "$integrity" | base64 -D; } | od -An -v -tx1 | tr -d ' \n')
  if command -v sha512sum >/dev/null 2>&1; then
    actual=$(sha512sum "$tmp/package.tgz" | cut -d ' ' -f 1)
  elif command -v shasum >/dev/null 2>&1; then
    actual=$(shasum -a 512 "$tmp/package.tgz" | cut -d ' ' -f 1)
  else
    fail "sha512sum or shasum is needed to check the download."
  fi
  if [ "${#expected}" -ne 128 ] || [ "$expected" != "$actual" ]; then
    fail "the checksum of $package@$version does not match npm's. Nothing was installed."
  fi

  tar -xzf "$tmp/package.tgz" -C "$tmp" package/bin/tamery ||
    fail "could not unpack $package@$version."
  chmod +x "$tmp/package/bin/tamery"
  mv -f "$tmp/package/bin/tamery" "$INSTALL_DIR/tamery"

  printf 'Installed Tamery CLI %s to %s\n' "$version" "$INSTALL_DIR/tamery"
  add_to_path
  # Bun's musl build links libstdc++ dynamically, and Alpine leaves it out of its base image.
  case "$target" in
    *-musl)
      if [ ! -e /usr/lib/libstdc++.so.6 ] && [ ! -e /lib/libstdc++.so.6 ]; then
        printf '\nTamery needs libstdc++ here. Install it first: apk add libstdc++\n'
      fi
      ;;
  esac
  printf '\nRun: %s machine\n' "$command_name"
}

main "$@"
