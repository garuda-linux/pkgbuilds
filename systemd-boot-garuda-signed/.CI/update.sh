#!/usr/bin/env bash
set -euo pipefail

PROJECT_API="https://gitlab.com/api/v4/projects/garuda-linux%2Ftools%2Fimage-builder"

latest="$(curl -sfL "$PROJECT_API/packages?package_name=systemd-boot-signed&package_type=generic&per_page=100" |
  jq -r '.[].version' | grep -E '^[0-9]+(\.[0-9]+)*-[0-9]+$' | sort -V | tail -n1)"
current="$(sed -n 's/^_sdver=//p' PKGBUILD)"

[[ "$latest" != "$current" ]] || exit 0

registry="$PROJECT_API/packages/generic/systemd-boot-signed/$latest"
sum() { curl -sfL "$registry/$1.sha256" | cut -d' ' -f1; }

sum_efi="$(sum systemd-bootx64.efi.signed)"
sum_crt="$(sum garuda-secureboot.crt)"
[[ ${#sum_efi} == 64 && ${#sum_crt} == 64 ]] || exit 1

echo "systemd-boot-garuda-signed: $current -> $latest"
sed -i -e "s/^_sdver=.*/_sdver=$latest/" -e 's/^pkgrel=.*/pkgrel=1/' PKGBUILD
awk -v a="$sum_efi" -v b="$sum_crt" '
  /^sha256sums=\(/ { print "sha256sums=("; print "  " a; print "  " b; print ")"; skip = 1; next }
  skip { if (/\)/) skip = 0; next }
  1
' PKGBUILD >PKGBUILD.new
mv PKGBUILD.new PKGBUILD

tmp="$(mktemp -d)"
cp PKGBUILD "$tmp/"

if ((EUID == 0)); then
  chown -R nobody "$tmp"
  # shellcheck disable=SC2024
  sudo -u nobody bash -c "cd '$tmp' && makepkg --printsrcinfo" >.SRCINFO
else
  (cd "$tmp" && makepkg --printsrcinfo) >.SRCINFO
fi

rm -r "$tmp"
