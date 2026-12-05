#!/usr/bin/bash

check() {
    return 255
}

depends() {
    echo systemd-bsod
}

install() {
    inst_multiple systemd-cat systemctl /usr/lib/garuda/boot-failure \
        "$systemdsystemunitdir/garuda-boot-failure.service" \
        "$systemdsystemunitdir/systemd-bsod.service.d/garuda-after-journald.conf"
    $SYSTEMCTL -q --root "$initdir" add-wants emergency.target garuda-boot-failure.service
}
