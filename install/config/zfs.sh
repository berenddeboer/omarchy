root_fstype=$(findmnt -n -o FSTYPE / 2>/dev/null || true)
[[ $root_fstype == "zfs" ]] || return 0

echo "Configuring ZFS root and encrypted homes"

root_dataset=$(findmnt -n -o SOURCE /)
pool=${root_dataset%%/*}
home_prefix="$pool/data/home"
zfs_helper_dir=/usr/share/omarchy/install/config/zfs

if [[ ! -f /usr/lib/security/pam_zfs_key.so ]]; then
  echo "Expected pam_zfs_key.so from zfs-utils" >&2
  exit 1
fi

mkdir -p /etc/mkinitcpio.conf.d /etc/zfs /etc/default
[[ -s /etc/hostid ]] || zgenhostid
zpool set cachefile=/etc/zfs/zpool.cache "$pool"

cat >/etc/mkinitcpio.conf.d/omarchy_hooks.conf <<'EOF'
MODULES+=(zfs)
# omarchy_zfs.conf adds the splash when ArchZFS can hand it the prompt.
HOOKS=(base udev keyboard autodetect microcode modconf kms keymap consolefont block zfs filesystems)

if [[ -f /etc/vconsole.conf ]]; then
  case $(. /etc/vconsole.conf && echo "${XKBLAYOUT%%,*}") in
    af | am | ara | bd | bg | by | et | ge | gr | il | in | iq | ir | kg | kh | kz | la | lk | mk | mm | mn | mv | np | rs | ru | sy | th | tj | ua) ;;
    *) FILES+=(/etc/vconsole.conf) ;;
  esac
fi
EOF
printf '%s\n' 'FILES+=(/etc/hostid)' >/etc/mkinitcpio.conf.d/zfs_hostid.conf

# omarchy:heredoc-expands paths=none -- $home_prefix is the dataset path under the
# root pool, and only root can create a pool or name it
cat >/etc/default/omarchy-zfs <<EOF
ZFS_HOME_DATASET_PREFIX=$home_prefix
EOF

bash "$zfs_helper_dir/pam-policy.sh" || exit 1

grep -Eq '^auth[[:space:]]+include[[:space:]]+zfs-key' /etc/pam.d/system-login || sed -i '/^auth[[:space:]]\+include[[:space:]]\+system-auth/a auth       include    zfs-key' /etc/pam.d/system-login
grep -Eq '^session[[:space:]]+include[[:space:]]+zfs-key' /etc/pam.d/system-login || sed -i '/^session[[:space:]]\+include[[:space:]]\+system-auth/i session    include    zfs-key' /etc/pam.d/system-login
grep -Eq '^password[[:space:]]+include[[:space:]]+zfs-key' /etc/pam.d/system-auth || sed -i '1ipassword   include      zfs-key' /etc/pam.d/system-auth
grep -Eq '^auth[[:space:]]+include[[:space:]]+zfs-key' /etc/pam.d/su-l || sed -i '/^auth[[:space:]]\+required[[:space:]]\+pam_unix\.so/a auth            include         zfs-key' /etc/pam.d/su-l
grep -Eq '^session[[:space:]]+include[[:space:]]+zfs-key' /etc/pam.d/su-l || sed -i '1isession    include      zfs-key' /etc/pam.d/su-l

grep -Eq '^auth[[:space:]]+include[[:space:]]+zfs-key' /etc/pam.d/system-login
grep -Eq '^session[[:space:]]+include[[:space:]]+zfs-key' /etc/pam.d/system-login
grep -Eq '^password[[:space:]]+include[[:space:]]+zfs-key' /etc/pam.d/system-auth
grep -Eq '^auth[[:space:]]+include[[:space:]]+zfs-key' /etc/pam.d/su-l
grep -Eq '^session[[:space:]]+include[[:space:]]+zfs-key' /etc/pam.d/su-l

systemctl enable zfs-import-cache.service zfs-import.target zfs-mount.service zfs.target
systemctl disable snapper-timeline.timer snapper-cleanup.timer limine-snapper-sync.service >/dev/null 2>&1 || true
systemctl mask tmp.mount >/dev/null
[[ -L /etc/systemd/system/tmp.mount && $(readlink /etc/systemd/system/tmp.mount) == /dev/null ]]
chmod 1777 /tmp /var/tmp
