# Install the PAM policy without changing initramfs or ZFS pool settings.
set -euo pipefail
source /etc/default/omarchy-zfs
home_prefix=${ZFS_HOME_DATASET_PREFIX:?}
zfs_helper_dir=/usr/share/omarchy/install/config/zfs
pam_file=$(mktemp /etc/pam.d/.zfs-key.XXXXXXXX)
trap 'rm -f "$pam_file"' EXIT

for helper in zfs-home-cleanup zfs-pam-cleanup-home zfs-pam-home-exists zfs-pam-verify-home; do
  [[ -x $zfs_helper_dir/$helper ]] || {
    echo "Expected executable ZFS helper: $zfs_helper_dir/$helper" >&2
    exit 1
  }
done

# omarchy:heredoc-expands paths=zfs_helper_dir -- zfs_helper_dir is the fixed
# absolute path under /usr/share/omarchy this file assigns above, and
# $home_prefix is the root pool's dataset path, which only root can create
cat >"$pam_file" <<EOF
#%PAM-1.0
# These guards do no credential setup. During pam_setcred a numeric jump
# can propagate PAM_IGNORE as an error and prevent greetd starting its greeter.
auth       [ignore=ignore success=ignore default=3] pam_succeed_if.so service in sddm:login:sshd:su-l:greetd:omarchy-login quiet
auth       [ignore=ignore default=2 success=ignore] pam_succeed_if.so uid >= 1000 quiet
auth       [ignore=ignore success=ignore default=1] pam_exec.so quiet $zfs_helper_dir/zfs-pam-home-exists
auth       required                   pam_zfs_key.so homes=$home_prefix runstatedir=/run/pam_zfs_key
# systemd's background login sessions have no PAM_TTY or password. Keep
# them out of ZFS session accounting without excluding TTY logins or greetd.
session    [success=9 default=ignore] pam_succeed_if.so service = login tty !~ ?* quiet
session    [success=ignore default=4] pam_succeed_if.so service in sddm:login:sshd:su-l:greetd:omarchy-login quiet
session    [default=3 success=ignore] pam_succeed_if.so uid >= 1000 quiet
session    [success=ignore default=2] pam_exec.so quiet $zfs_helper_dir/zfs-pam-home-exists
session    optional                   pam_zfs_key.so homes=$home_prefix runstatedir=/run/pam_zfs_key
session    required                   pam_exec.so type=open_session quiet $zfs_helper_dir/zfs-pam-verify-home
session    [success=ignore default=3] pam_succeed_if.so service in sddm:login:sshd:su-l:greetd:omarchy-login quiet
session    [default=2 success=ignore] pam_succeed_if.so uid >= 1000 quiet
session    [success=1 default=ignore] pam_succeed_if.so service = systemd-user quiet
session    optional                   pam_exec.so type=close_session seteuid quiet $zfs_helper_dir/zfs-pam-cleanup-home
password   [default=2 success=ignore] pam_succeed_if.so uid >= 1000 quiet
password   [success=ignore default=1] pam_exec.so quiet $zfs_helper_dir/zfs-pam-home-exists
password   required                   pam_zfs_key.so homes=$home_prefix runstatedir=/run/pam_zfs_key
EOF

chmod 0644 "$pam_file"
mv -fT "$pam_file" /etc/pam.d/zfs-key
