#!/bin/bash
exec >> /var/log/vfio-hook.log 2>&1
echo "=== START $(date) ==="
set -x

# Stop display manager and persistence daemon
systemctl stop lightdm.service
systemctl stop nvidia-persistenced.service 2>/dev/null || true
sleep 2

# Unbind VT consoles and EFI framebuffer
for vt in /sys/class/vtconsole/vtcon*/bind; do
  [ -e "$vt" ] && echo 0 > "$vt"
done
if [ -e /sys/bus/platform/drivers/efi-framebuffer/unbind ]; then
  echo efi-framebuffer.0 > /sys/bus/platform/drivers/efi-framebuffer/unbind 2>/dev/null || true
fi

# Unload NVIDIA modules and abort safely if still in use
modprobe -r nvidia_drm nvidia_modeset nvidia_uvm nvidia
if lsmod | grep -q "^nvidia"; then
  echo "ERROR: nvidia modules still loaded, aborting detach to prevent lockup"
  exit 1
fi

# Load vfio-pci and bind via sysfs (never call virsh inside a hook)
modprobe vfio-pci
for dev in 0000:09:00.0 0000:09:00.1; do
  echo "vfio-pci" > /sys/bus/pci/devices/$dev/driver_override
  [ -e /sys/bus/pci/devices/$dev/driver/unbind ] && echo "$dev" > /sys/bus/pci/devices/$dev/driver/unbind
  echo "$dev" > /sys/bus/pci/drivers/vfio-pci/bind
done
