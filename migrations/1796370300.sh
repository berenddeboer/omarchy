echo "Use OpenZFS PAM to unlock encrypted homes at the Omarchy login screen"

[[ $(findmnt -n -o FSTYPE /) == "zfs" && -f /etc/default/omarchy-zfs && -f /etc/pam.d/zfs-key ]] || exit 0
policy=/usr/share/omarchy/install/config/zfs/pam-policy.sh
if [[ ! -f $policy ]]; then
  echo "Waiting for the Omarchy package with the OpenZFS login policy"
  exit 75
fi
sudo bash "$policy"
