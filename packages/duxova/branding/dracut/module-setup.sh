#!/usr/bin/bash
# The question for the passphrase in the language of the system. systemd has it in English only.

check() {
    require_binaries plymouth sed grep || return 1
    return 0
}

depends() {
    echo plymouth systemd-ask-password
}

install() {
    local language texts=/usr/share/duxova/boot-prompt
    language=$(sed -n 's/^LANG="\?\([a-z]*\).*/\1/p' "${dracutsysrootdir-}/etc/locale.conf" 2> /dev/null)
    [[ $language && -s ${dracutsysrootdir-}$texts/$language ]] || return 0

    inst_multiple sed sleep grep /usr/lib/systemd/systemd-reply-password
    inst_simple "$texts/$language" /usr/share/duxova/boot-prompt/text
    inst_script "$moddir/duxova-ask-password" /usr/libexec/duxova-ask-password
    inst_simple "$moddir/language.conf" /usr/lib/systemd/system/systemd-ask-password-plymouth.service.d/language.conf
    inst_simple "$moddir/letters.conf" /usr/lib/systemd/system/plymouth-start.service.d/letters.conf
    inst_multiple -o /usr/lib/locale/C.utf8/LC_* /usr/lib/locale/C.utf8/LC_MESSAGES/*
    # Plymouth takes over the locale only if this file is there; that is how it knows the initramfs.
    mkdir -p "$initdir/usr/share/locale/nl/LC_MESSAGES"
    : > "$initdir/usr/share/locale/nl/LC_MESSAGES/plymouth.mo"
    # Plymouth has one font here, without Chinese, Japanese and Korean.
    if [[ -s ${dracutsysrootdir-}$texts/$language.otf ]]; then
        inst_simple "$texts/$language.otf"
        ln -sfn "$texts/$language.otf" "$initdir/usr/share/fonts/Plymouth.ttf"
    fi
}
