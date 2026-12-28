#!/bin/bash
# station-check.sh: read-only check of one DGX Station GB300 against the settings in
# https://al-engr.com/dgx-station-gb300-how-we-run-it.html  (machine-readable: dgx-station-gb300-how-we-run-it.json)
# Changes nothing. Run it on the Station. Some checks need root to read (firewall, ssh config);
# without passwordless sudo they report "needs-root" instead of guessing.
# Output: one JSON object per line: {"id","what","expected","actual","status"}  status: ok | differs | needs-root | n/a
# Usage: bash station-check.sh            (JSON lines)
#        bash station-check.sh --table    (human-readable)
set -u
TABLE=0; [ "${1:-}" = "--table" ] && TABLE=1
SUDO=""; sudo -n true 2>/dev/null && SUDO="sudo -n"
esc() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g' | tr -d '\n'; }
emit() { # id what expected actual status
  if [ $TABLE = 1 ]; then printf '%-10s %-8s %-46s expected=%s actual=%s\n' "$5" "$1" "$2" "$3" "$4"
  else printf '{"id":"%s","what":"%s","expected":"%s","actual":"%s","status":"%s"}\n' "$1" "$(esc "$2")" "$(esc "$3")" "$(esc "$4")" "$5"; fi; }
cmp() { [ "$4" = "$3" ] && emit "$1" "$2" "$3" "$4" ok || emit "$1" "$2" "$3" "$4" differs; }
root() { [ -n "$SUDO" ]; }
GB=$(nvidia-smi --query-gpu=pci.bus_id,name --format=csv,noheader 2>/dev/null | awk -F', ' '/GB300/{print $1; exit}')
CARD=$(nvidia-smi --query-gpu=pci.bus_id,name --format=csv,noheader 2>/dev/null | awk -F', ' '!/GB300/{print $1; exit}')

# --- software baseline
mi=$(cat /var/log/installer/media-info 2>/dev/null | head -c 60); [ -e /etc/dgx-release ] && dr=present || dr=absent
case "$mi" in "Ubuntu OEM"*) emit SW-1 "factory image (OEM Ubuntu, not DGX OS)" "Ubuntu OEM …; /etc/dgx-release absent" "$mi; /etc/dgx-release $dr" ok;;
  *) emit SW-1 "factory image (OEM Ubuntu, not DGX OS)" "Ubuntu OEM …; /etc/dgx-release absent" "${mi:-no media-info}; /etc/dgx-release $dr" differs;; esac
k=$(uname -r); cmp SW-2 "kernel" "7.0.0-1028-nvidia-64k" "$k"
fb=0; for v in /boot/vmlinuz-*; do o=${v#/boot/vmlinuz-}; [ "$o" = "$k" ] && continue; [ "$(modinfo -k "$o" -F version nvidia 2>/dev/null)" = "$(cat /sys/module/nvidia/version 2>/dev/null)" ] && fb=$((fb+1)); done
[ "$fb" -ge 1 ] && emit SW-2b "other kernels with this driver's GPU module (fallback)" ">=1" "$fb" ok || emit SW-2b "other kernels with this driver's GPU module (fallback)" ">=1" "$fb" differs
d=$(nvidia-smi --query-gpu=driver_version --format=csv,noheader 2>/dev/null | head -1); cmp SW-3 "GPU driver" "595.112.07" "${d:-none}"
m=$(modinfo -k "$k" -F version nvidia 2>/dev/null); cmp SW-3b "nvidia module for running kernel = driver" "${d:-none}" "${m:-missing}"
h=$(apt-mark showhold 2>/dev/null | wc -l | tr -d ' '); cmp SW-4 "apt holds" "0" "$h"
w=$(dpkg-query -W -f='${Status}' hwe-dgx-gb300ws-meta 2>/dev/null); cmp SW-4b "GB300 workstation meta package" "install ok installed" "${w:-not installed}"
ua=$(apt-config dump 2>/dev/null | awk -F'"' '/^APT::Periodic::Unattended-Upgrade /{print $2}')
bl=$(apt-config dump 2>/dev/null | grep -c '^Unattended-Upgrade::Package-Blacklist:: "nvidia-driver-"')
ls_=$(stat -c %Y /var/lib/apt/periodic/update-success-stamp 2>/dev/null || echo 0); nl=$(find /var/lib/apt/lists -maxdepth 1 -type f -name '*Packages*' -printf '%T@\n' 2>/dev/null | sort -n | tail -1 | cut -d. -f1); [ "${nl:-0}" -gt "$ls_" ] && ls_=$nl
age=$(( ( $(date +%s) - ls_ ) / 86400 )); [ "$age" -le 7 ] && emit SW-5b "age of the apt package lists, days" "<=7" "$age" ok || emit SW-5b "age of the apt package lists, days" "<=7" "$age" differs
cmp SW-5 "unattended-upgrades on; kernel+driver blacklisted" "1; blacklist present" "${ua:-unset}; $([ "$bl" -ge 1 ] && echo blacklist present || echo no blacklist)"
cdi=$(nvidia-ctk cdi list 2>/dev/null | grep -c '^nvidia.com/gpu=GPU-'); cmp SW-6 "CDI devices by UUID (both GPUs)" "2" "$cdi"
# --- memory
cg=$(awk -F'"' '/CoherentGPUMemoryMode/{print $2}' /proc/driver/nvidia/params 2>/dev/null); cmp MEM-1 "coherent memory mode (CDMM)" "driver" "${cg:-unset}"
mt=$(awk '/MemTotal/{print $2}' /proc/meminfo); [ "$mt" -lt 600000000 ] && emit MEM-1b "MemTotal kB (~518.5 M with CDMM)" "<600000000" "$mt" ok || emit MEM-1b "MemTotal kB (~518.5 M with CDMM)" "<600000000" "$mt" differs
sw=$(awk '/SwapTotal/{print $2}' /proc/meminfo); nb=$(sysctl -n kernel.numa_balancing); cmp MEM-2 "swap kB / NUMA balancing" "0/0" "$sw/$nb"
cmp MEM-3 "boot target / desktop (gdm)" "multi-user.target/inactive" "$(systemctl get-default 2>/dev/null)/$(systemctl is-active gdm 2>/dev/null)"
# --- power
if [ -n "$GB" ]; then mc=$(nvidia-smi -i "$GB" -q -d POWER | awk '/Module Power Readings/{m=1} m&&/Current Power Limit/{print int($5); exit}')
  mr=$(nvidia-smi -i "$GB" -q -d POWER | awk '/Module Power Readings/{m=1} m&&/Requested Power Limit/{print int($5); exit}')
  cmp PWR-1 "GB300 module limit current/requested (card 76-300 W)" "1250/1600" "${mc:-?}/${mr:-?}"
else emit PWR-1 "GB300 module limit" "1250/1600" "no GB300 found" differs; fi
if [ -n "$CARD" ]; then cl=$(nvidia-smi -i "$CARD" --query-gpu=power.limit,power.default_limit --format=csv,noheader,nounits | awk -F', ' '{printf "%d/%d", $1, $2}')
  cmp PWR-2 "add-in card power limit / default" "300/300" "$cl"
else emit PWR-2 "add-in card power limit" "300/300" "no add-in GPU" n/a; fi
# --- storage
md=$(awk '/^md0 /{getline; print $NF}' /proc/mdstat); cmp STO-1 "OS RAID1 (md0) both members" "[UU]" "${md:-no md0}"
mf=$(findmnt -no FSTYPE /models 2>/dev/null); ms=$(findmnt -no SOURCE /models 2>/dev/null)
case "$ms" in /dev/md*|/dev/nvme*) cmp STO-2 "/models on local NVMe (fstype)" "xfs" "${mf:-not mounted}";; *) emit STO-2 "/models on local NVMe" "local md/nvme, xfs" "${ms:-not mounted} ${mf}" differs;; esac
# STO-3: each md0 drive has an EFI partition that GRUB updates and the firmware can boot
if grep -q '^md0 ' /proc/mdstat; then
  disks=$(for p in $(awk '/^md0 /{for(i=5;i<=NF;i++){sub(/\[.*/,"",$i); print $i}}' /proc/mdstat); do lsblk -dno PKNAME /dev/$p; done | sort -u)
  inst=$(debconf-show grub-efi-arm64 2>/dev/null | awk -F': ' '/grub-efi\/install_devices:/{print $2}' | tr ',' ' ')
  inst_real=$(for x in $inst; do readlink -f "$x"; done); boot=$(efibootmgr 2>/dev/null | tr 'A-F' 'a-f')
  nd=0; ne=0; ni=0; nb=0
  for d in $disks; do nd=$((nd+1))
    esp=$(lsblk -nro NAME,PARTTYPE /dev/$d | awk 'tolower($2)=="c12a7328-f81f-11d2-ba4b-00a0c93ec93b"{print $1; exit}')
    [ -n "$esp" ] || continue; ne=$((ne+1))
    echo "$inst_real" | grep -qx "/dev/$esp" && ni=$((ni+1))
    pu=$(lsblk -no PARTUUID /dev/$esp | tr 'A-F' 'a-f'); [ -n "$pu" ] && echo "$boot" | grep -q "$pu" && nb=$((nb+1)); done
  cmp STO-3 "OS drives: with EFI partition / on GRUB install list / with boot entry" "$nd/$nd/$nd" "$ne/$ni/$nb"
else emit STO-3 "either OS drive can boot" "md0 mirror" "no md0" n/a; fi
# --- network (ConnectX-8 interface names as on our WS300)
for i in enP1p3s0f0np0 enP1p3s0f1np1; do
  if [ -e /sys/class/net/$i ]; then cmp NET-1:$i "MTU on fabric interface" "9000" "$(cat /sys/class/net/$i/mtu)"; cmp NET-1b:$i "cable detected (link)" "1" "$(cat /sys/class/net/$i/carrier 2>/dev/null || echo down)"
  else emit NET-1:$i "fabric interface" "present" "absent" n/a; fi; done
cmp NET-2 "arp_ignore / arp_announce / rp_filter (all)" "1/2/2" "$(sysctl -n net.ipv4.conf.all.arp_ignore)/$(sysctl -n net.ipv4.conf.all.arp_announce)/$(sysctl -n net.ipv4.conf.all.rp_filter)"
# --- security
cmp SEC-1 "net.mptcp.enabled (hardening)" "0" "$(sysctl -n net.mptcp.enabled 2>/dev/null)"
cmp SEC-4 "user.max_user_namespaces (CVE-2026-99284)" "0" "$(sysctl -n user.max_user_namespaces)"
if root; then pa=$($SUDO sshd -T 2>/dev/null | awk '/^passwordauthentication /{print $2}'); cmp SEC-3 "ssh password login" "no" "${pa:-unknown}"
else emit SEC-3 "ssh password login" "no" "" needs-root; fi
# --- boot
gt=$(awk -F= '/^GRUB_RECORDFAIL_TIMEOUT=/{print $2}' /etc/default/grub | tail -1); cmp BOOT-1 "GRUB menu wait after a 'failed' boot, seconds" "3" "${gt:-unset (30)}"
f0=$(awk '$1=="0"{print $2}' /proc/fb 2>/dev/null); emit BOOT-2 "display output with the text console (fb0)" "the one your screen is on" "${f0:-none}" n/a
