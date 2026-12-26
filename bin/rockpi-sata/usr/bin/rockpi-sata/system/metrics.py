#!/usr/bin/env python3

"""System and configured filesystem metrics used by the OLED display."""

import os
import re
import socket
import shutil
import time
from pathlib import Path

_disk_cache = {"time": 0, "key": None, "info": None}
_MOUNT_ESCAPE = re.compile(r"\\([0-7]{3})")


def _unescape_mount(value):
    return _MOUNT_ESCAPE.sub(lambda match: chr(int(match.group(1), 8)), value)


def _mounted_paths():
    """Return mountpoints currently present in /proc/mounts."""
    mounted = set()
    for line in Path("/proc/mounts").read_text().splitlines():
        fields = line.split()
        if len(fields) >= 2:
            mounted.add(os.path.normpath(_unescape_mount(fields[1])))
    return mounted


def get_info(key):
    if key == "up":
        seconds = int(float(Path("/proc/uptime").read_text().split()[0]))
        days, remainder = divmod(seconds, 86400)
        hours, remainder = divmod(remainder, 3600)
        minutes = remainder // 60
        if days:
            duration = f'{days} day{"s" if days != 1 else ""}'
        elif hours:
            duration = f"{hours}:{minutes:02d}"
        else:
            duration = f"{minutes} min"
        return f"Uptime: {duration}"
    if key == "ip":
        try:
            with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as connection:
                connection.connect(("1.1.1.1", 53))
                address = connection.getsockname()[0]
            return f"IP {address}"
        except OSError:
            return "IP unavailable"
    if key == "cpu":
        return f"CPU Load: {os.getloadavg()[0]:.2f}"
    if key == "men":
        memory = {}
        for line in Path("/proc/meminfo").read_text().splitlines():
            name, value = line.split(":", maxsplit=1)
            if name in ("MemTotal", "MemAvailable"):
                memory[name] = int(value.split()[0])
        used = (memory["MemTotal"] - memory["MemAvailable"]) // 1024
        total = memory["MemTotal"] // 1024
        return f"Mem: {used}/{total}MB"
    raise ValueError(f"Unknown system information key: {key}")


def get_cpu_temp(config):
    temp = float(Path("/sys/class/thermal/thermal_zone0/temp").read_text().strip()) / 1000
    if config.oled.f_temp:
        return "CPU Temp: {:.0f}°F".format(temp * 1.8 + 32)
    return "CPU Temp: {:.1f}°C".format(temp)


def get_disk_info(config):
    """Return (mountpoint, usage) rows for configured, currently mounted paths.

    A configured path that is not mounted is reported as N/A rather than
    accidentally showing the usage of the parent filesystem.
    """
    paths = tuple(config.mounts.paths)
    now = time.time()
    if _disk_cache["key"] != paths or not _disk_cache["time"] or now - _disk_cache["time"] > 30:
        mounted = _mounted_paths()
        info = []
        for path in paths:
            normalized = os.path.normpath(path)
            if normalized not in mounted:
                usage = "N/A"
            else:
                try:
                    disk = shutil.disk_usage(path)
                    usage = f"{disk.used * 100 // disk.total}%" if disk.total else "N/A"
                except OSError:
                    usage = "N/A"
            info.append((path, usage))
        _disk_cache.update(time=now, key=paths, info=info)
    return list(_disk_cache["info"])
