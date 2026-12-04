echo "Repair greetd credential setup for the OpenZFS login policy"

policy=/usr/share/omarchy/install/config/zfs/pam-policy.sh
[[ $(findmnt -n -o FSTYPE /) == "zfs" && -f /etc/default/omarchy-zfs ]] || exit 0
grep -qF 'auth       [success=ignore default=3] pam_succeed_if.so service in sddm:login:sshd:su-l:greetd:omarchy-login quiet' /etc/pam.d/zfs-key || exit 0
if ! grep -qF 'ignore=ignore' "$policy"; then
  echo "Waiting for the Omarchy package with the corrected ZFS login policy"
  exit 75
fi
sudo bash "$policy"
