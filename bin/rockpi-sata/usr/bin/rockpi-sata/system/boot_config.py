#!/usr/bin/env python3

"""Raspberry Pi boot-overlay setup helpers used by the installer."""

import os


def enable_required_overlays():
    config_path = next(
        (path for path in ("/boot/firmware/config.txt", "/boot/config.txt") if os.path.isfile(path)),
        None,
    )
    if config_path is None:
        raise FileNotFoundError("Could not find the Raspberry Pi config.txt")
    with open(config_path, "r", encoding="utf-8") as file:
        lines = file.read().splitlines()
    required = (
        "dtparam=i2c_arm=on",
        "dtoverlay=w1-gpio",
        "dtoverlay=pwm,pin=13,func=4",
    )
    missing = [setting for setting in required if not any(line.strip() == setting for line in lines)]
    if missing:
        lines.extend(["", "[all]", *missing])
        with open(config_path, "w", encoding="utf-8") as file:
            file.write("\n".join(lines) + "\n")
