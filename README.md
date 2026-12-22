# Omarchy

Omarchy is a beautiful, fun & agentic Linux distribution by DHH.

Read more at [omarchy.org](https://omarchy.org).

## Omarchy on ZFS

The `quattro-on-zfs` branch adds OpenZFS root filesystems, encrypted home directories and bootable snapshots to Omarchy. You can try the system as it was before an update and return to your current system with a normal reboot.

### Installation and encryption

On x86_64 UEFI machines, follow the [ZFS installer instructions](https://github.com/berenddeboer/omarchy-iso/tree/quattro-on-zfs#zfs-support) and choose **ZFS (encrypted home, experimental)**. **Installation erases the selected disk.** The installer leaves the root dataset (`zroot/ROOT/default`) and system logs unencrypted. Your login password unlocks your encrypted home dataset (`zroot/data/home/<user>`).

If you already have a natively encrypted ZFS root configured with `keylocation=prompt`, both normal and snapshot boots prompt for its passphrase before login. On the Omarchy unlock screen, press **Escape** to use the console prompt instead. A separately encrypted home still unlocks at login.

### Boot a previous ZFS root

With systemd-boot active and Secure Boot off, `omarchy update` creates a writable copy-on-write clone of the root dataset before changing packages. Each dated entry has its own Unified Kernel Image (UKI) with the matching kernel and initramfs. Omarchy keeps the five newest entries and skips protected clones during cleanup.

- **At startup:** Hold **Space** as the firmware hands off to systemd-boot, then select **Omarchy snapshot** by date and time.
- **From a terminal:** Run `omarchy snapshot list`, then `omarchy snapshot boot NUMBER` with the number shown for the snapshot you want. This selects it for one boot.
- **To create a snapshot manually:** Run `omarchy snapshot create` from the normal system.

Run `findmnt -n -o SOURCE /` to check which root is active. Changes to the clone persist until it expires. **Your home stays current**, so edits to personal files carry over to the normal system.

Reboot normally to return to the current root. There is no automatic rollback, and `omarchy snapshot restore` is unavailable on ZFS. See [ZFS boot and recovery](docs/boot.md#zfs-roots-on-this-branch) for the switch from Limine, upgrade behavior and cleanup rules.

## The Omarchy Manual

The manual lives in [`manual/`](manual/), which is its authoritative source.

- [Welcome to Omarchy!](manual/01-welcome-to-omarchy.md)

**The Basics**

- [Getting Started](manual/02-getting-started.md)
- [Coming From Mac or Windows](manual/03-coming-from-mac-or-windows.md)
- [Navigation](manual/04-navigation.md)
- [The top bar](manual/05-the-top-bar.md)
- [Themes](manual/06-themes.md)
- [Hotkeys](manual/07-hotkeys.md)
- [Unified Clipboard & History](manual/08-unified-clipboard-history.md)
- [Reminders](manual/09-reminders.md)
- [Notices](manual/10-notices.md)
- [Text Extraction & Dictation](manual/11-text-extraction-dictation.md)
- [Screenshots & Recording](manual/12-screenshots-recording.md)
- [Toggles, idle & screensaver](manual/13-toggles-idle-screensaver.md)
- [Omarchy CLI](manual/14-omarchy-cli.md)

**The Applications**

- [Terminal](manual/15-terminal.md)
- [Neovim](manual/16-neovim.md)
- [AI](manual/17-ai.md)
- [Development Tools](manual/18-development-tools.md)
- [Shell Tools](manual/19-shell-tools.md)
- [Shell Functions](manual/20-shell-functions.md)
- [TUIs](manual/21-tuis.md)
- [GUIs](manual/22-guis.md)
- [Browsers](manual/23-browsers.md)
- [Commercial apps/services](manual/24-commercial-apps-services.md)
- [Web Apps](manual/25-web-apps.md)
- [Gaming](manual/26-gaming.md)
- [Filling out PDFs](manual/27-filling-out-pdfs.md)
- [Windows VM](manual/28-windows-vm.md)
- [Other Packages](manual/29-other-packages.md)

**Configuration**

- [Updates](manual/30-updates.md)
- [Dotfiles](manual/31-dotfiles.md)
- [Shell plugins](manual/32-shell-plugins.md)
- [Monitors](manual/33-monitors.md)
- [Keyboard, Mouse, Trackpad](manual/34-keyboard-mouse-trackpad.md)
- [Networking](manual/35-networking.md)
- [System sleep](manual/36-system-sleep.md)
- [Hardware authentication](manual/37-hardware-authentication.md)
- [Fonts](manual/38-fonts.md)
- [Backgrounds](manual/39-backgrounds.md)
- [Prompt](manual/40-prompt.md)
- [Branding](manual/41-branding.md)
- [Common tweaks](manual/42-common-tweaks.md)
- [Making your own theme](manual/43-making-your-own-theme.md)

**The Rest**

- [Mac support](manual/44-mac-support.md)
- [Troubleshooting](manual/45-troubleshooting.md)
- [FAQ](manual/46-faq.md)
- System snapshots: [ZFS](#boot-a-previous-zfs-root) · [Btrfs](manual/47-system-snapshots.md)
- [Security](manual/48-security.md)
- [Omarchy on...](manual/49-omarchy-on.md)
- [Dual Boot Install](manual/50-dual-boot-install.md)
- [Unattended Installs](manual/51-unattended-installs.md)

## License

Omarchy is released under the [MIT License](https://opensource.org/licenses/MIT).
