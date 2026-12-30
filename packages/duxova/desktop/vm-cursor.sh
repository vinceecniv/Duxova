# Sessions that the login screen starts by itself; see 60-duxova-vm-cursor.
if [ -z "${WAYLAND_DISPLAY-}" ] && [ "$(/usr/lib/systemd/user-environment-generators/60-duxova-vm-cursor)" ]; then
  export WLR_NO_HARDWARE_CURSORS=1
fi
