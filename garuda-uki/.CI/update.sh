#!/usr/bin/env bash
set -euo pipefail

PROJECT_API="https://gitlab.com/api/v4/projects/garuda-linux%2Ftools%2Fimage-builder"

latest="$(curl -sfL "$PROJECT_API/packages?package_name=garuda-uki&package_type=generic&per_page=100" |
  jq -r '.[].version' | grep -E '^[0-9]+(\.[0-9]+)+-[0-9]+$' | sort -V | tail -n1)"
current="$(sed -n 's/^_kver=//p' PKGBUILD)"

[[ "$latest" != "$current" ]] || exit 0

registry="$PROJECT_API/packages/generic/garuda-uki/$latest"
sum() { curl -sfL "$registry/$1.sha256" | cut -d' ' -f1; }

sum_generic="$(sum garuda-linux-garuda.efi)"
sum_eac="$(sum garuda-linux-garuda-eac.efi)"
[[ ${#sum_generic} == 64 && ${#sum_eac} == 64 ]] || exit 1

echo "garuda-uki: $current -> $latest"
sed -i -e "s/^_kver=.*/_kver=$latest/" -e 's/^pkgrel=.*/pkgrel=1/' \
  -e 's|^_eac_url=.*|_eac_url="$_registry/garuda-linux-garuda-eac.efi"|' PKGBUILD
awk -v a="$sum_generic" -v b="$sum_eac" '
  /^sha256sums=\(/ { print "sha256sums=("; print "  " a; print "  " b; print ")"; skip = 1; next }
  skip { if (/\)/) skip = 0; next }
  1
' PKGBUILD >PKGBUILD.new
mv PKGBUILD.new PKGBUILD

tmp="$(mktemp -d)"
cp PKGBUILD garuda-uki.install garuda-uki-eac.install "$tmp/"

if ((EUID == 0)); then
  chown -R nobody "$tmp"
  # shellcheck disable=SC2024
  sudo -u nobody bash -c "cd '$tmp' && makepkg --printsrcinfo" >.SRCINFO
else
  (cd "$tmp" && makepkg --printsrcinfo) >.SRCINFO
fi

rm -r "$tmp"
