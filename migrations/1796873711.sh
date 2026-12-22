echo "Keep background login sessions out of encrypted ZFS home accounting"

[[ $(findmnt -n -o FSTYPE /) == "zfs" && -f /etc/default/omarchy-zfs && -f /etc/pam.d/zfs-key ]] || exit 0
policy=/usr/share/omarchy/install/config/zfs/pam-policy.sh
guard='pam_succeed_if.so service = login tty !~ ?* quiet'
grep -qF "$guard" /etc/pam.d/zfs-key && exit 0
grep -qF 'session    optional                   pam_zfs_key.so homes=' /etc/pam.d/zfs-key || exit 0
if ! grep -qF "$guard" "$policy"; then
  echo "Waiting for the Omarchy package with the background login guard"
  exit 75
fi
sudo bash "$policy"
