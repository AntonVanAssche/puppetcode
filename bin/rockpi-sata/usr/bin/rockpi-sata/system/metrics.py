#!/usr/bin/env python3

"""System and disk metrics used by the OLED display."""

import os
import shutil
import socket
import time
from pathlib import Path

_disk_cache = {"time": 0, "info": None}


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


def get_disk_info(state):
    if not _disk_cache["time"] or time.time() - _disk_cache["time"] > 30:
        mounts = {}
        for line in Path("/proc/mounts").read_text().splitlines():
            source, mountpoint, *_ = line.split()
            mounts[source] = mountpoint.replace("\\040", " ")
        root = shutil.disk_usage("/")
        info = {"root": f"{root.used * 100 // root.total}%"}
        for disk_name in state.get_disks():
            mountpoint = mounts.get(f"/dev/{disk_name}")
            if mountpoint:
                usage = shutil.disk_usage(mountpoint)
                info[disk_name] = f"{usage.used * 100 // usage.total}%"
            else:
                info[disk_name] = ""
        _disk_cache["info"] = list(zip(*info.items()))
        _disk_cache["time"] = time.time()
    return _disk_cache["info"]
