#!/bin/bash
exec >> /var/log/vfio-hook.log 2>&1
echo "=== STOP $(date) ==="
set -x

for dev in 0000:09:00.0 0000:09:00.1; do
  [ -e /sys/bus/pci/devices/$dev/driver/unbind ] && echo "$dev" > /sys/bus/pci/devices/$dev/driver/unbind
  echo "" > /sys/bus/pci/devices/$dev/driver_override
done

modprobe -r vfio-pci 2>/dev/null || true

for dev in 0000:09:00.0 0000:09:00.1; do
  echo "$dev" > /sys/bus/pci/drivers_probe
done

modprobe nvidia_drm nvidia_modeset nvidia_uvm nvidia
for vt in /sys/class/vtconsole/vtcon*/bind; do
  [ -e "$vt" ] && echo 1 > "$vt"
done

systemctl start lightdm.service
