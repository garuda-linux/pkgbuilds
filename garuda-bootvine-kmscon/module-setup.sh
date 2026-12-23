#!/usr/bin/bash

check() {
  return 255
}

depends() {
  echo bootvine
}

install() {
  local xkb_dir keyboard=/etc/X11/xorg.conf.d/00-keyboard.conf config=/usr/lib/garuda/bootvine-kmscon.toml
  local -a fonts xkb
  fonts=(/usr/share/fonts/garuda-bootvine-kmscon/*.ttf)

  xkb_dir=$(realpath /usr/share/X11/xkb)
  mapfile -t xkb < <(find "$xkb_dir" -type f)

  inst_multiple bash kmscon /usr/lib/garuda/bootvine-kmscon /usr/lib/kmscon/mod-freetype.so /etc/fonts/fonts.conf \
    "$systemdsystemunitdir/bootvine.service.d/50-garuda-kmscon.conf" \
    "${fonts[@]}" "${xkb[@]}"
  [[ $xkb_dir == /usr/share/X11/xkb ]] || inst_symlink /usr/share/X11/xkb

  # No locale1 in the initrd, so kmscon gets the layout of the system from its config, kmscon.conf up to kmscon 10
  mkdir -p "$initdir/etc/kmscon" "$initdir${config%/*}"
  sed -nE 's/^\s*Option\s+"Xkb(Layout|Model|Variant|Options)"\s+"(.*)"/xkb-\L\1\E=\2/p' \
    "$keyboard" 2>/dev/null >"$initdir/etc/kmscon/kmscon.conf"
  {
    cat "$config"
    printf '\n[keyboard]\n'
    sed -nE 's/^\s*Option\s+"Xkb(Layout|Model|Variant|Options)"\s+"(.*)"/\L\1\E = "\2"/p' "$keyboard" 2>/dev/null
  } >"$initdir$config"
}
