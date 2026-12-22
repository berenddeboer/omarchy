echo "Stage a two-boot switch from Limine to systemd-boot on Omarchy ZFS"

[[ -d /sys/firmware/efi && -f /etc/default/omarchy-zfs && $(findmnt -n -o FSTYPE /) == "zfs" ]] || exit 0
omarchy-pkg-present omarchy-boot-systemd && exit 0
omarchy-pkg-present omarchy-boot || exit 0

# Confirmation and kernel updates run the packaged commands even in a dev session.
if ! grep -q '^--migrate-zfs)' /usr/bin/omarchy-boot-switch; then
  echo "Waiting for the Omarchy package with ZFS boot migration support"
  exit 75
fi

sudo /usr/bin/omarchy-boot-switch --migrate-zfs
if grep -qx 'phase=trial' /var/lib/omarchy/boot/state; then
  omarchy-state set reboot-required
fi
