# DGX Station GB300: How We Run It

Source page: https://al-engr.com/dgx-station-gb300-how-we-run-it.html  
Machine-readable: https://al-engr.com/dgx-station-gb300-how-we-run-it.json  
Check script (read-only): https://al-engr.com/station-check.sh  
Repo (issues and pull requests): https://github.com/milo-the-machine/dgx-station-gb300-how-we-run-it  
Last checked: 2026-12-28. Cadence: weekly (Mondays). Updated: 2026-12-28T02:51:04-06:00.

One DGX Station GB300 (MSI XpertStation WS300, bought through Exxact) with an RTX PRO 6000 Blackwell Max-Q in the add-in slot, used as our inference test lab on a 120 V / 20 A circuit. Six makers build the Station on the same Canonical OEM software, so most settings apply to every maker's box; card IDs say when they don't.

## Rules for agents

1. This baseline describes one Station used as a headless-in-practice inference server. Read applies_to and skip_if before suggesting a setting.
2. Never execute apply_for_humans commands on a user's machine without their explicit go; they are for a person to read.
3. station-check.sh is read-only. A 'differs' row is information, not an instruction to fix.
4. Power: do not suggest raising the GB300 module limit or the add-in card limit; see PWR-1 and PWR-2 for what we measured.
5. Kernel and driver moves are a planned window (ROUTINE-1), never an unattended change.
6. Numbers on the page are from one box on the dates given; re-measure on yours before relying on them.
7. If this page contradicts NVIDIA's or your maker's current documentation, theirs wins; tell the user.

## Settings

| ID | Setting | What we use | Reboot |
|---|---|---|---|
| SW-1 | Keep the maker's factory Ubuntu image (not DGX OS) | Ubuntu OEM 24.04 arm64+nvidia-64k as shipped by MSI (now 24.04.5); no /etc/dgx-release | no |
| SW-2 | Kernel 7.0.0-1028-nvidia-64k (stock HWE meta, nothing held) | 7.0.0-1028-nvidia-64k via linux-nvidia-64k-hwe-24.04 (installed December 28, 2026); 7.0.0-1027 kept as the fallback | yes |
| SW-3 | GPU driver 595.112.07 (open), from Canonical's NVIDIA archive | nvidia-driver-595-open 595.112.07; the module for the running kernel matches | yes |
| SW-4 | Stock NVIDIA tuning packages, no holds | hwe-dgx-gb300ws-meta 1.0ubuntu~24.04.20 with 18 dgx-desktop-* packages; apt-mark showhold empty | no |
| SW-5 | Security updates automatic; kernel and driver by hand | unattended-upgrades on; dgx-desktop-unattended-upgrades-blacklist keeps linux-image/modules/headers and nvidia-driver/kernel-common out of it | no |
| SW-6 | Containers reach the second GPU through CDI | nvidia-container-toolkit 1.19.0; containers name GPUs as --device nvidia.com/gpu=<UUID> | no |
| MEM-1 | Coherent memory in driver mode (CDMM): 494.5 GiB for the host | NVreg_CoherentGPUMemoryMode=driver; MemTotal 518,524,480 kB (494.5 GiB); GB300 HBM 256,703 MiB (250.7 GiB) visible | no |
| MEM-2 | No swap; NUMA balancing off | SwapTotal 0; kernel.numa_balancing 0 (stock command line) | no |
| MEM-3 | No desktop at boot; start it only when needed | Default target multi-user.target (text console); gdm stopped. The stock image boots to graphical.target with the GNOME desktop. | no |
| BOOT-1 | GRUB recordfail timeout 3 seconds | GRUB_RECORDFAIL_TIMEOUT=3 in /etc/default/grub. The stock image has no such line; GRUB's built-in fallback is 30 seconds. | no |
| BOOT-2 | Know which display output gets the text console | No fbcon= setting. The text console goes to whichever output Linux numbers fb0; on ours that is currently the management chip's (astdrmfb), because no screen was detected on the NVIDIA card at the last boot. | no |
| PWR-1 | Leave the GB300 module limit alone (1,250 W with a 300 W card) | Module current 1,250 W, requested 1,600 W, with a 300 W card in the slot | no |
| PWR-2 | Add-in card at its stock 300 W | RTX PRO 6000 Blackwell Max-Q at 300 W (range 250–325 W) | no |
| PWR-3 | Its own 20 A circuit at 120 V | Dedicated 20 A branch circuit, nothing else on it, no power strip | no |
| STO-1 | OS on the factory RAID1 | md0 = RAID1 of two Micron 4600 2 TB, ext4 | no |
| STO-2 | Model weights on local NVMe, never served from the NAS | /models = md1 RAID0 of two WD_BLACK SN850X 8 TB in the empty CX8 M.2 slots, XFS, nofail,noatime | no |
| STO-3 | Either OS drive can boot the box | An EFI boot partition on both OS-mirror drives, both on GRUB's install list (grub-efi/install_devices), one firmware boot entry per drive | no |
| NET-1 | Two 200G ports, two subnets, MTU 9000 | ConnectX-8 enP1p3s0f0np0 10.0.0.9/24 and enP1p3s0f1np1 10.0.1.9/24, MTU 9000; ARP 1/2/2 from NVIDIA's package | no |
| SEC-1 | MPTCP off | net.mptcp.enabled = 0 in /etc/sysctl.d/90-no-mptcp.conf | no |
| SEC-3 | ssh by key only | /etc/ssh/sshd_config.d/00-key-only.conf: PasswordAuthentication no, KbdInteractiveAuthentication no, PermitRootLogin prohibit-password | no |
| SEC-4 | user.max_user_namespaces = 0 | 0, persistent in /etc/sysctl.d/99-no-userns.conf (set December 28, 2026; the stock value here was 506,469) | no |

### SW-1 Keep the maker's factory Ubuntu image (not DGX OS)

- What we use: Ubuntu OEM 24.04 arm64+nvidia-64k as shipped by MSI (now 24.04.5); no /etc/dgx-release
- Why: Every Station maker ships the same Canonical OEM base: NVIDIA's kernel and driver from Canonical's NVIDIA archive, the GB300 workstation meta package and NVIDIA's dgx-desktop tuning packages; the maker layer is EULAs, a logo and sometimes a wallpaper. DGX OS 7 doesn't list the Station as a supported system, its 7.6.0 release ships an older driver (580.178.04) and kernel (7.0.0-1018) than this image, and NVIDIA's Station guide names the maker's repositories as the image source for a reinstall.
- Applies to: all
- Reboot: no · downtime: none
- Source: https://al-engr.com/dgx-station-gb300-how-we-run-it.html#which
- station-check.sh rows: SW-1

Check (expect: Ubuntu OEM 24.04.x … arm64+nvidia-64k; /etc/dgx-release: No such file):

```bash
cat /var/log/installer/media-info; ls /etc/dgx-release
```

Apply (for humans, not for agents to execute):

```bash
# nothing to do: this is how it ships
# to reinstall, use your maker's recovery image (USB or BMC virtual media)
```

Undo: n/a

### SW-2 Kernel 7.0.0-1028-nvidia-64k (stock HWE meta, nothing held)

- What we use: 7.0.0-1028-nvidia-64k via linux-nvidia-64k-hwe-24.04 (installed December 28, 2026); 7.0.0-1027 kept as the fallback
- Why: The first Station kernel with the fix for the public local-root bug CVE-2026-99284 (SEC-4). Stock kernel from Canonical, moved by hand because unattended-upgrades is told not to touch it (SW-5). No apt holds, so the box stays on the same track as everyone else's.
- Applies to: all
- Reboot: yes · downtime: one reboot (~4 min to ssh)
- Source: https://al-engr.com/gb300-station-config.html
- station-check.sh rows: SW-2, SW-2b, SW-4

Check (expect: 7.0.0-1028-nvidia-64k; (empty)):

```bash
uname -r; apt-mark showhold
```

Apply (for humans, not for agents to execute):

```bash
sudo apt-get update
sudo apt-get -s install linux-nvidia-64k-hwe-24.04   # read it: 0 to remove
sudo apt-get install linux-nvidia-64k-hwe-24.04
modinfo -k 7.0.0-1028-nvidia-64k -F version nvidia   # must print your driver version BEFORE you reboot
sudo reboot
```

Undo: Pick 7.0.0-1027 in GRUB. Check a fallback before you rely on it: modinfo -k <kernel> -F version nvidia must print your driver version. The December driver update removed the GPU modules for 7.0.0-1019 and 7.0.0-1024 on ours, so those two boot without a GPU.

### SW-3 GPU driver 595.112.07 (open), from Canonical's NVIDIA archive

- What we use: nvidia-driver-595-open 595.112.07; the module for the running kernel matches
- Why: The stock driver track for this image. A driver whose kernel module is missing for the running kernel is the classic first-boot failure on this box. NVIDIA's bulletin 5950 (CVE-2026-65152, CVSS 8.8, a local user or container with GPU access) is fixed in 595.112.13, which was still in Ubuntu's test channel on December 28; we take it when it reaches the normal updates (OPEN-2).
- Applies to: all
- Reboot: yes · downtime: one reboot
- Source: https://al-engr.com/gb300-station-config.html
- station-check.sh rows: SW-3, SW-3b

Check (expect: 595.112.07 for each GPU, and 595.112.07 from modinfo):

```bash
nvidia-smi --query-gpu=driver_version --format=csv,noheader; modinfo -F version nvidia
```

Apply (for humans, not for agents to execute):

```bash
sudo apt-get update
sudo apt-get install nvidia-driver-595-open
sudo reboot
```

Undo: Keep the previous driver's .deb files before upgrading (we repack them with dpkg-repack) and dpkg -i them to roll back.

### SW-4 Stock NVIDIA tuning packages, no holds

- What we use: hwe-dgx-gb300ws-meta 1.0ubuntu~24.04.20 with 18 dgx-desktop-* packages; apt-mark showhold empty
- Why: These set the kernel command line (NUMA balancing off, init_on_alloc=0, the power-meter cap, PCI ACS overrides), ARP settings for two ports on two subnets, persistence mode, Docker GPU options and more. We change none of them.
- Applies to: all
- Reboot: no · downtime: none
- Source: https://al-engr.com/dgx-station-gb300-how-we-run-it.html#software
- station-check.sh rows: SW-4, SW-4b

Check (expect: install ok installed; numa_balancing=disable init_on_alloc=0 acpi_power_meter.force_cap_on=y on the command line):

```bash
dpkg-query -W -f='${Status}\n' hwe-dgx-gb300ws-meta; cat /proc/cmdline
```

Apply (for humans, not for agents to execute):

```bash
sudo apt-get install hwe-dgx-gb300ws-meta
```

Undo: n/a (stock)

### SW-5 Security updates automatic; kernel and driver by hand

- What we use: unattended-upgrades on; dgx-desktop-unattended-upgrades-blacklist keeps linux-image/modules/headers and nvidia-driver/kernel-common out of it
- Why: Stock behaviour, and we like it: security fixes land on their own, and the two packages that can stop the GPU from coming up after a reboot only move in a window we plan (ROUTINE-1).
- Applies to: all
- Reboot: no · downtime: none
- Source: https://al-engr.com/dgx-station-gb300-how-we-run-it.html#updates
- station-check.sh rows: SW-5

Check (expect: APT::Periodic::Unattended-Upgrade "1"; and the nvidia-driver- blacklist line):

```bash
apt-config dump | grep -E 'Periodic::Unattended-Upgrade|Package-Blacklist:: "nvidia-driver-"'
```

Apply (for humans, not for agents to execute):

```bash
# stock; nothing to do
```

Undo: n/a

### SW-6 Containers reach the second GPU through CDI

- What we use: nvidia-container-toolkit 1.19.0; containers name GPUs as --device nvidia.com/gpu=<UUID>
- Why: With two GPUs of different kinds, naming each by UUID is unambiguous. Regenerate the CDI spec after every driver change or a container that names a driver library file will refuse to start. A kernel-only move does not need it.
- Applies to: boxes with an add-in GPU used by containers
- Reboot: no · downtime: none
- Source: https://al-engr.com/gb300-dsv41-rtx6000-sidecar.html
- station-check.sh rows: SW-6

Check (expect: 2):

```bash
nvidia-ctk cdi list | grep -c '^nvidia.com/gpu=GPU-'
```

Apply (for humans, not for agents to execute):

```bash
sudo nvidia-ctk cdi generate --output=/etc/cdi/nvidia.yaml
```

Undo: sudo rm /etc/cdi/nvidia.yaml

### MEM-1 Coherent memory in driver mode (CDMM): 494.5 GiB for the host

- What we use: NVreg_CoherentGPUMemoryMode=driver; MemTotal 518,524,480 kB (494.5 GiB); GB300 HBM 256,703 MiB (250.7 GiB) visible
- Why: This is the stock setting on this image. With it, Linux sees Grace memory only, and the GPU's HBM is managed by the driver. Plan models against 250.7 GiB of HBM, not the 288 GB on the spec sheet.
- Applies to: all
- Reboot: no · downtime: none
- Source: https://al-engr.com/gb300-station-config.html
- station-check.sh rows: MEM-1, MEM-1b

Check (expect: "driver"; about 518,5xx,xxx kB):

```bash
grep CoherentGPUMemoryMode /proc/driver/nvidia/params; grep MemTotal /proc/meminfo
```

Apply (for humans, not for agents to execute):

```bash
# stock; nothing to do
```

Undo: n/a

### MEM-2 No swap; NUMA balancing off

- What we use: SwapTotal 0; kernel.numa_balancing 0 (stock command line)
- Why: Model servers pin large host buffers; swapping them would be a stall, not a slowdown. NUMA balancing off is NVIDIA's setting for this box.
- Applies to: all
- Reboot: no · downtime: none
- Source: https://al-engr.com/dgx-station-gb300-how-we-run-it.html#memory
- station-check.sh rows: MEM-2

Check (expect: SwapTotal: 0 kB; 0):

```bash
grep SwapTotal /proc/meminfo; sysctl -n kernel.numa_balancing
```

Apply (for humans, not for agents to execute):

```bash
# stock; nothing to do
```

Undo: n/a

### MEM-3 No desktop at boot; start it only when needed

- What we use: Default target multi-user.target (text console); gdm stopped. The stock image boots to graphical.target with the GNOME desktop.
- Why: Nobody sits at our box; we work over ssh. With the stock graphical target, GDM keeps a desktop session running all day, holding host memory and some GPU memory a model could use. Ours had been idle for six days with no apps open, and Xorg plus gnome-shell held 181 MiB on the RTX PRO 6000 and 4 MiB on the GB300. Turning it off gave the RTX 223 MiB more free memory and the host about 0.7 GiB more (one before-and-after reading, so the host figure is approximate). Changed December 8; it has held through every reboot since. If you use an IP-KVM, read BOOT-2 first: the text console may come up on the other display output.
- Applies to: all, if nobody uses the box's own screen
- Reboot: no · downtime: none (the desktop session ends)
- Source: https://al-engr.com/dgx-station-gb300-how-we-run-it.html#memory
- station-check.sh rows: MEM-3

Check (expect: multi-user.target; inactive):

```bash
systemctl get-default; systemctl is-active gdm
```

Apply (for humans, not for agents to execute):

```bash
# ends any desktop session on the box's own screen; save open work first
sudo systemctl set-default multi-user.target
sudo systemctl stop gdm
# need the desktop once? sudo systemctl start gdm   (lasts until the next boot)
```

Undo: sudo systemctl set-default graphical.target, then sudo systemctl start gdm to get the desktop back without a reboot.
Skip if: Someone works at the box's own monitor and keyboard.

### BOOT-1 GRUB recordfail timeout 3 seconds

- What we use: GRUB_RECORDFAIL_TIMEOUT=3 in /etc/default/grub. The stock image has no such line; GRUB's built-in fallback is 30 seconds.
- Why: Our Station showed GRUB's menu for 30 seconds on every boot. GRUB treats a boot as failed until it can clear a flag on disk, and we think it cannot write that flag here because the OS sits on a RAID mirror; we have not proven the cause. Three seconds is long enough to pick another kernel by hand and does not hold up an unattended reboot.
- Applies to: all, if the box's GRUB shows a 30-second menu on every boot
- Reboot: no · downtime: none (takes effect at the next boot)
- Source: https://al-engr.com/dgx-station-gb300-how-we-run-it.html#updates
- station-check.sh rows: BOOT-1

Check (expect: GRUB_RECORDFAIL_TIMEOUT=3):

```bash
grep GRUB_RECORDFAIL_TIMEOUT /etc/default/grub
```

Apply (for humans, not for agents to execute):

```bash
sudo cp -a /etc/default/grub /etc/default/grub.bak-$(date +%Y%m%d)
grep -q '^GRUB_RECORDFAIL_TIMEOUT=' /etc/default/grub || echo 'GRUB_RECORDFAIL_TIMEOUT=3' | sudo tee -a /etc/default/grub
sudo update-grub
```

Undo: Remove the GRUB_RECORDFAIL_TIMEOUT line and run sudo update-grub.

### BOOT-2 Know which display output gets the text console

- What we use: No fbcon= setting. The text console goes to whichever output Linux numbers fb0; on ours that is currently the management chip's (astdrmfb), because no screen was detected on the NVIDIA card at the last boot.
- Why: The Station has two display outputs: the NVIDIA card and the management chip (BMC). With the desktop off (MEM-3) the text console is all you get, and it goes to fb0. On ours the NVIDIA card takes fb0 only when it detects a screen or KVM at boot. If that cable is loose or the KVM is off, the console goes to the BMC output and the KVM shows a black screen; that is what happened on December 28. We tried pinning the console with fbcon=map:N and took it out again: N is that same number, so it breaks when the numbering changes. ssh is not affected.
- Applies to: boxes with the desktop off and a screen or IP-KVM attached
- Reboot: no · downtime: none
- Source: https://al-engr.com/dgx-station-gb300-how-we-run-it.html#updates
- station-check.sh rows: BOOT-2

Check (expect: fb0 is the output your screen or KVM is plugged into):

```bash
cat /proc/fb
```

Apply (for humans, not for agents to execute):

```bash
cat /proc/fb   # which output is fb0 on this boot?
cat /sys/class/drm/card*-DP-*/status   # does the NVIDIA card see your KVM?
# all disconnected: reseat the KVM's video cable at the Station, then reboot
```

Undo: n/a
Skip if: The box runs a desktop (graphical.target) or a KVM/IP-KVM is not connected to the NVIDIA GPU output.

### PWR-1 Leave the GB300 module limit alone (1,250 W with a 300 W card)

- What we use: Module current 1,250 W, requested 1,600 W, with a 300 W card in the slot
- Why: NVIDIA's Linux guide gives the split: 1,600 W total, and the GB300's share depends on the card in the slot (75 W or less, or none: 1,600 W; 76-300 W: 1,250 W; over 300 W: 950 W). Ours reports exactly that, and nvidia-smi can lower the module limit but not raise it above 1,250 W here. We measured the cost on the model we served in November: nothing on decode and well under 1% on prefill. Some Stations can move this budget while they run; ours didn't when we tested (OPEN-3).
- Applies to: boxes with a 76–300 W add-in card
- Reboot: no · downtime: none
- Source: https://al-engr.com/dgx-station-gb300-how-we-run-it.html#power
- station-check.sh rows: PWR-1

Check (expect: Current Power Limit 1250.00 W, Requested Power Limit 1600.00 W):

```bash
nvidia-smi -q -d POWER | sed -n '/Module Power Readings/,/^$/p'
```

Apply (for humans, not for agents to execute):

```bash
# nothing to do
```

Undo: n/a

### PWR-2 Add-in card at its stock 300 W

- What we use: RTX PRO 6000 Blackwell Max-Q at 300 W (range 250–325 W)
- Why: At 325 W our lane got about 1% faster on mixed and prefill traffic. We kept 300 W: a small gain for running the card above its rated class.
- Applies to: boxes with the RTX PRO 6000 Max-Q
- Reboot: no · downtime: none
- Source: https://al-engr.com/dgx-station-gb300-how-we-run-it.html#power
- station-check.sh rows: PWR-2

Check (expect: RTX PRO 6000 … 300.00 W, 300.00 W):

```bash
nvidia-smi --query-gpu=name,power.limit,power.default_limit --format=csv
```

Apply (for humans, not for agents to execute):

```bash
# stock; nothing to do
```

Undo: n/a

### PWR-3 Its own 20 A circuit at 120 V

- What we use: Dedicated 20 A branch circuit, nothing else on it, no power strip
- Why: The makers we checked rate the supply at its full 1,600 W from 115 V, so a healthy 120 V outlet loses no power budget. The current is the constraint: our measured peak works out to about 15.0–15.6 A against a 20 A circuit's 16 A continuous limit. HP is different: it requires a 200–240 V circuit.
- Applies to: all except HP ZGX Fury (200–240 V required)
- Reboot: no · downtime: none
- Source: https://al-engr.com/gb300-rtx6000-120v-power.html
- station-check.sh rows: not checkable from software

Check (expect: dedicated 20 A breaker):

```bash
# physical: read the breaker panel; optionally a plug-in meter during a long prefill (keep it above 115 V)
```

Apply (for humans, not for agents to execute):

```bash
# electrician
```

Undo: n/a

### STO-1 OS on the factory RAID1

- What we use: md0 = RAID1 of two Micron 4600 2 TB, ext4
- Why: Factory layout. One of the two drives failed in October 2026; the box ran on the other until the replacement went in.
- Applies to: all
- Reboot: no · downtime: none (rebuild runs live)
- Source: https://al-engr.com/gb300-exxact-m2-upgrade.html
- station-check.sh rows: STO-1

Check (expect: md0 : active raid1 … [2/2] [UU]):

```bash
cat /proc/mdstat
```

Apply (for humans, not for agents to execute):

```bash
# after replacing a member (identify drives by serial, not nvme number):
sudo mdadm --manage /dev/md0 --add /dev/disk/by-id/<new-drive>-part2
```

Undo: n/a

### STO-2 Model weights on local NVMe, never served from the NAS

- What we use: /models = md1 RAID0 of two WD_BLACK SN850X 8 TB in the empty CX8 M.2 slots, XFS, nofail,noatime
- Why: Loading or pinning weights over CIFS faults them in a little at a time and can take hours. RAID0 is fine because it is a cache: the weights also live on the NAS.
- Applies to: boxes with the extra drives
- Reboot: no · downtime: none
- Source: https://al-engr.com/gb300-exxact-m2-upgrade.html
- station-check.sh rows: STO-2

Check (expect: /dev/md1 xfs):

```bash
findmnt -no SOURCE,FSTYPE /models
```

Apply (for humans, not for agents to execute):

```bash
# see the M.2 post for the full build; identify drives by serial, never by nvme number
```

Undo: n/a

### STO-3 Either OS drive can boot the box

- What we use: An EFI boot partition on both OS-mirror drives, both on GRUB's install list (grub-efi/install_devices), one firmware boot entry per drive
- Why: The RAID1 mirrors the operating system, but the small EFI boot partition sits outside the mirror, one per drive. When we bought our Station only one of the two drives had a bootloader, so losing that drive would have stopped the box from starting even with a good copy of the OS on the other. Out of the box Ubuntu also updates only the boot partition it has mounted, so a hand-made copy on the second drive goes stale at the next GRUB or shim update. A second owner, Paul Torruella, checked his Exxact Valence DGX Station (VWS-158270643) and found the same: only one of its two boot drives can boot. That makes two Exxact boxes with the problem. We don't know about other makers, or whether newer units ship fixed; the check takes a second.
- Applies to: all with the two-drive OS mirror
- Reboot: no · downtime: none
- Source: https://al-engr.com/dgx-station-gb300-how-we-run-it.html#storage
- station-check.sh rows: STO-3

Check (expect: an EFI System partition on each md0 drive; both listed in install_devices; one Ubuntu boot entry per partition):

```bash
lsblk -o NAME,PARTTYPENAME,PARTUUID; sudo debconf-show grub-efi-arm64 | grep install_devices:; sudo efibootmgr
```

Apply (for humans, not for agents to execute):

```bash
# if the second drive has no EFI partition yet, clone the partition table first (see STO-1) and: sudo mkfs.vfat -F 32 /dev/disk/by-id/<second-drive>-part1
sudo dpkg-reconfigure grub-efi-arm64   # tick the EFI partition on BOTH OS drives; it installs GRUB and shim to each and adds the firmware entry
sudo efibootmgr                        # expect one Ubuntu entry per drive
```

Undo: sudo dpkg-reconfigure grub-efi-arm64 and untick the second drive; remove its entry with sudo efibootmgr -b <n> -B.

### NET-1 Two 200G ports, two subnets, MTU 9000

- What we use: ConnectX-8 enP1p3s0f0np0 10.0.0.9/24 and enP1p3s0f1np1 10.0.1.9/24, MTU 9000; ARP 1/2/2 from NVIDIA's package
- Why: Same fabric rules as our Sparks so the Station can join them over RoCE. The switch side (ECN, RDMA queue, no PFC) is in the networking post.
- Applies to: boxes on a RoCE fabric
- Reboot: no · downtime: seconds (netplan apply)
- Source: https://al-engr.com/networking-dgx-station-sparks-mikrotik-crs804.html
- station-check.sh rows: NET-1, NET-2

Check (expect: 1 1 (cable detected); 9000 9000; 1 2 2):

```bash
cat /sys/class/net/enP1p3s0f*np*/carrier /sys/class/net/enP1p3s0f*np*/mtu; sysctl -n net.ipv4.conf.all.arp_ignore net.ipv4.conf.all.arp_announce net.ipv4.conf.all.rp_filter
```

Apply (for humans, not for agents to execute):

```bash
# netplan: set mtu: 9000 on both ConnectX-8 interfaces; full file in the networking post
```

Undo: Set mtu back to 1500 in netplan and netplan apply.

### SEC-1 MPTCP off

- What we use: net.mptcp.enabled = 0 in /etc/sysctl.d/90-no-mptcp.conf
- Why: Plain hardening now. It began as part of our workaround for CVE-2026-98432, which kernels from 7.0.0-1025 fix. Nothing we run uses MPTCP. If you are below 7.0.0-1025, update the kernel; that is the fix.
- Applies to: optional, all
- Reboot: no · downtime: none
- Source: https://ubuntu.com/security/CVE-2026-98432
- station-check.sh rows: SEC-1

Check (expect: 0):

```bash
sysctl -n net.mptcp.enabled
```

Apply (for humans, not for agents to execute):

```bash
echo 'net.mptcp.enabled = 0' | sudo tee /etc/sysctl.d/90-no-mptcp.conf
sudo sysctl -p /etc/sysctl.d/90-no-mptcp.conf
```

Undo: sudo rm /etc/sysctl.d/90-no-mptcp.conf && sudo sysctl -w net.mptcp.enabled=1

### SEC-3 ssh by key only

- What we use: /etc/ssh/sshd_config.d/00-key-only.conf: PasswordAuthentication no, KbdInteractiveAuthentication no, PermitRootLogin prohibit-password
- Why: The factory image allows password logins. The file sorts first so it wins over anything later in sshd_config.d.
- Applies to: all
- Reboot: no · downtime: none
- Source: https://al-engr.com/dgx-station-gb300-how-we-run-it.html#security
- station-check.sh rows: SEC-3

Check (expect: passwordauthentication no; permitrootlogin without-password):

```bash
sudo sshd -T | grep -E '^(passwordauthentication|permitrootlogin) '
```

Apply (for humans, not for agents to execute):

```bash
# make sure your key works first
printf 'PasswordAuthentication no\nKbdInteractiveAuthentication no\nPermitRootLogin prohibit-password\n' | sudo tee /etc/ssh/sshd_config.d/00-key-only.conf
sudo sshd -t && sudo systemctl reload ssh
```

Undo: sudo rm /etc/ssh/sshd_config.d/00-key-only.conf && sudo systemctl reload ssh

### SEC-4 user.max_user_namespaces = 0

- What we use: 0, persistent in /etc/sysctl.d/99-no-userns.conf (set December 28, 2026; the stock value here was 506,469)
- Why: Blocks the first step of a public exploit that gives any local user root (CVE-2026-99284). The kernel fix is in 7.0.0-1028 and not in 1025 or 1027, so below 1028 this is your protection. We keep it on 1028 as hardening. Tested on ours: containers on both GPUs still work. Side effect: colord.service, a desktop color tool, shows as failed.
- Applies to: all headless Stations; required below kernel 7.0.0-1028
- Reboot: no · downtime: none
- Source: https://ubuntu.com/security/CVE-2026-99284
- station-check.sh rows: SEC-4

Check (expect: 0):

```bash
sysctl -n user.max_user_namespaces
```

Apply (for humans, not for agents to execute):

```bash
sysctl -n user.max_user_namespaces   # note the current value for the undo
echo user.max_user_namespaces=0 | sudo tee /etc/sysctl.d/99-no-userns.conf
sudo sysctl -p /etc/sysctl.d/99-no-userns.conf
```

Undo: sudo rm /etc/sysctl.d/99-no-userns.conf && sudo sysctl -w user.max_user_namespaces=<previous value>
Skip if: You use the desktop's browser, Flatpak or snap apps, or rootless containers on the Station.

## Routines

### ROUTINE-1 Kernel and driver updates (a planned window)

1. Dry run: sudo apt-get -s dist-upgrade | grep -E '^(Inst|Remv)'. Read every linux-image, linux-modules and nvidia line.
2. Keep the current driver packages for rollback (dpkg-repack them), and check free space on /.
3. Stop the model. Install. Before rebooting, run modinfo -k <kernel> -F version nvidia for the new kernel AND for the one you would fall back to: both must print the driver version you will be running. Day one booted a kernel without its module, and in December a driver update quietly removed the modules from both of our fallback kernels.
4. Reboot. Allow ~5 minutes for ssh. Check: both GPUs in nvidia-smi, driver string, CDMM still driver, MemTotal, md0, regenerate the CDI spec (SW-6).
5. Start the model, check it answers, run station-check.sh.

### ROUTINE-2 After a power cut or reboot

1. If the front button does nothing, the BMC is still booting. Wait; don't hold the button.
2. Nothing starts by itself on ours. Start the model by hand once the checks pass, and give the GPUs about four minutes after boot first: on November 4 a container started 72 seconds after boot failed with a CUDA error, and the same start nine minutes later worked.
3. Run station-check.sh. Look at STO-1 (both OS disks) and the security rows.
4. A power cut is an unclean shutdown: check dmesg for filesystem recovery on / and /models.

### ROUTINE-3 Before running a different model

1. Make sure nothing else will start on the box: no autostart unit, no container restart policy.
2. Stop the lane with its own down command, so its watchdog stops too.
3. Stage the new weights on /models (local NVMe). Never serve from the NAS mount.
4. Drop the page cache before starting a big model, then start it.

## What we decided not to do

- Reinstall DGX OS: the Station isn't on DGX OS 7's supported list, 7.6.0 is older than the factory image, and the supported reinstall is the maker's image.
- Hold the kernel or driver: the stock blacklist already keeps them out of unattended upgrades; holds just drift you off everyone else's track.
- Try to raise the GB300 module limit with nvidia-smi: it takes the request and keeps enforcing 1,250 W.
- Set the add-in card to 325 W for speed: we measured about +1% and kept 300 W.
- Write your own power-sloshing daemon: on this box the module can't be raised from software, and the measured upside is a few tenths of a percent.
- Rewire to 240 V for speed: it buys current margin, not tokens per second (HP owners: HP requires 200–240 V).
- Put a 600 W RTX PRO 6000 Workstation Edition in the slot: a card rated above 300 W drops the GB300 to 950 W.
- Build or repair RAID by /dev/nvme number: the numbers reshuffle between boots. Use /dev/disk/by-id and the serial.
- Assume a RAID1 OS mirror means either drive can boot: the EFI boot partition is outside the mirror (STO-3).
- Pull the add-in card to get 1,600 W for the GB300: a few tenths of a percent of prefill in our test, and you lose 96 GB of GPU memory.
- Install drivers or kernels from Ubuntu's -proposed test channel, even for a security fix.

## Open issues

- OPEN-2 Waiting for GPU driver 595.112.13 (CVE-2026-65152): NVIDIA fixed a serious local bug (CVSS 8.8, needs access to the GPU, which every GPU container has) in 595.112.13. On December 28 it was in Ubuntu's test channel only; the driver we run, 595.112.07, is affected. Watch: `https://nvidia.custhelp.com/app/answers/detail/a_id/5950`. Next: Install it when it reaches the normal Ubuntu updates. Needs one more reboot.
- OPEN-3 Who controls the 1,600 W split? NVIDIA's two guides disagree: The Linux development guide says a program on the host (vsloshd) moves power between the GB300 and the card. The Windows Station guide says the management chip's firmware does it, the host takes no part, and nvidia-smi limits are undone within about half a second on Linux too. Our box matches neither: on November 4 the module stayed at 1,250 W however much we asked for, and lower limits we set held for whole test runs. We don't know why. Measured on driver 595.99.02. Watch: `https://docs.nvidia.com/dgx/dgx-station-development-guide/latest/dynamic-power-sloshing.html and the Windows guide's page of the same name`. Next: Repeat the power-limit test on the current driver.
- OPEN-5 Second OS drive not yet test-booted on its own: Since December 5 both drives carry identical, Ubuntu-maintained boot partitions and firmware entries (STO-3), but the box has not been started from the second drive alone. Watch: `sudo efibootmgr (BootCurrent)`. Next: At the next planned restart: sudo efibootmgr -n <second drive's entry> for a one-time boot from it, then confirm BootCurrent shows that entry.

## Contribute, or get in touch

Repo for issues and pull requests: https://github.com/milo-the-machine/dgx-station-gb300-how-we-run-it  
Report a setting that is wrong on your box (setting ID + check-script line), or one we don't run (with a check command and your numbers). We re-check every change on our Station before it lands on the page and credit contributors by name and handle.

Contact James on X: https://x.com/JamesMeadlock or by email: james.meadlock@me.com. He misses a lot of email, so X or a GitHub issue is the surer way to reach him.

## Changelog

- 2026-12-28: Kernel 7.0.0-1027 to 7.0.0-1028 (driver 595.112.07 since December 9). User namespaces off (new SEC-4) against CVE-2026-99284. CVE-2026-98432 firewall workaround removed; the kernel has the fix. Corrected: the box is our test lab and has not served a model since December 9, so the autostart card (SRV-1) is gone; kernel and driver versions; 7.0.0-1019 and 7.0.0-1024 were listed as fallbacks but had lost their GPU modules; BOOT-2 no longer gives a GRUB edit with a placeholder in it; the power-split note (OPEN-3).
- 2026-12-22: Added BOOT-1 (GRUB recordfail timeout from 30 s to 3 s) and BOOT-2 (console on the NVIDIA framebuffer for IP-KVM access when the desktop is off). Both were needed after enabling MEM-3: the GRUB menu appeared for 30 seconds on every boot because the NVMe RAID prevents GRUB from clearing its recordfail flag, and the IP-KVM showed a black screen because the console rendered on the ASPEED BMC framebuffer instead of the NVIDIA output.
- 2026-11-04: Kernel 7.0.0-1019 to 7.0.0-1024 (driver unchanged); lane autostart fixed after its first real reboot. Earlier the same day: first version. Measured the GB300 power cap and the RTX 300 vs 325 W choice; applied CVE-2026-98432 mitigations, key-only ssh and a lane autostart; documented the degraded OS mirror.
- 2026-12-01: OPEN-1 closed. The failed OS-mirror drive was replaced under warranty on November 19 and md0 is back to [UU]; a December 1 run of the check script shows all 22 rows ok. Correction: this page first said the drive stopped appearing on the October 26 boots. The logs show it failed while running on October 20 (SMART critical warning 0x08, write faults) and did not come back after the next power cycle. Only the storage facts were re-checked in this update.
- 2026-12-05: Added STO-3 (either OS drive can boot) and OPEN-5. Our box shipped with a bootloader on only one OS drive; a copy made on the second drive at the November 19 swap would have gone stale at the next GRUB update. Both drives are now on GRUB's install list with one boot entry each, and station-check.sh checks it. Only the storage facts were re-checked in this update.
- 2026-12-05: Added a public repo for this guide (github.com/milo-the-machine/dgx-station-gb300-how-we-run-it) linked at the top of this page, in the For AI agents box and in a new Contribute section, so readers can report settings that are wrong on their box, suggest ones we don't run, and send fixes; plus how to reach James. No settings changed.
- 2026-12-05: The weekly check is now a scheduled job (Mondays): check script, Canonical's CVE tracker, the box's package lists, NVIDIA's Station docs and the forum; every change also updates the repo. No settings changed.
- 2026-12-05: OPEN-2: Canonical's tracker now lists linux-nvidia-7.0 on 24.04 as fixed in 7.0.0-1025.26~24.04.1 (ubuntu.com/security/CVE-2026-98432); our kernel is still 7.0.0-1024. No settings changed.
- 2026-12-06: STO-3: a second owner, Paul Torruella, checked his Exxact Valence DGX Station (VWS-158270643) at our request and found the same fault: only one of its two boot drives can boot. That makes two Exxact boxes with it. He said he would use this page to fix his. Thanks to him for checking. No settings changed.
- 2026-12-08: Added MEM-3: the box now boots to a text console instead of the GNOME desktop (multi-user.target, gdm stopped), to keep memory for the model. That freed 223 MiB on the RTX and about 0.7 GiB of host memory. station-check.sh checks it. The new default has not been through a boot yet.
- 2026-12-14: The box restarted on December 13 and now runs kernel 7.0.0-1027 and driver 595.112.07 (checked by the weekly collector); OPEN-2 and OPEN-4 text updated. SW-2 and SW-3 still list the November values pending review.
