#!/usr/bin/env python3

"""SATA power GPIO control and attached-disk discovery."""

import os
import time
from pathlib import Path
import gpiod
from .gpio import GPIOD_V2, gpiochip_path

_chip = None
_request = None
_lines = []


def _request_lines(enabled: bool):
    global _chip, _request, _lines
    chip_name = os.environ["SATA_CHIP"]
    line_numbers = (int(os.environ["SATA_LINE_1"]), int(os.environ["SATA_LINE_2"]))
    if GPIOD_V2:
        chip = gpiod.Chip(gpiochip_path(chip_name))
        settings = gpiod.LineSettings(direction=gpiod.line.Direction.OUTPUT)
        value = gpiod.line.Value.ACTIVE if enabled else gpiod.line.Value.INACTIVE
        request = chip.request_lines(
            config={line_numbers: settings},
            consumer="sata_power",
            output_values={line: value for line in line_numbers},
        )
        _chip, _request, _lines = chip, request, []
        return
    chip = gpiod.Chip(str(chip_name))
    lines = []
    try:
        for number in line_numbers:
            line = chip.get_line(number)
            line.request(consumer="sata_power", type=gpiod.LINE_REQ_DIR_OUT)
            lines.append(line)
            line.set_value(int(enabled))
    except Exception:
        for line in lines:
            line.release()
        chip.close()
        raise
    _chip, _request, _lines = chip, None, lines


def _set_lines(enabled: bool):
    if _request is not None:
        value = gpiod.line.Value.ACTIVE if enabled else gpiod.line.Value.INACTIVE
        for number in (int(os.environ["SATA_LINE_1"]), int(os.environ["SATA_LINE_2"])):
            _request.set_value(number, value)
    else:
        for line in _lines:
            line.set_value(int(enabled))


def _release_lines():
    global _chip, _request, _lines
    if _request is not None:
        _request.release()
    for line in _lines:
        line.release()
    if _chip is not None and hasattr(_chip, "close"):
        _chip.close()
    _chip, _request, _lines = None, None, []


def list_block_devices():
    devices = []
    for disk in sorted(Path("/sys/block").glob("sd[a-d]")):
        devices.append(disk.name)
        devices.extend(part.name for part in sorted(disk.iterdir()) if (part / "partition").is_file())
    return devices


def turn_on(state):
    before = list_block_devices()
    _request_lines(True)
    time.sleep(0.5)
    deadline = time.monotonic() + 10
    expected = [Path("/sys/block") / f"sd{letter}" for letter in "abcd"]
    while not all(path.exists() for path in expected) and time.monotonic() < deadline:
        time.sleep(0.1)
    time.sleep(0.5)
    state.set_disks(sorted(set(list_block_devices()) - set(before)))


def turn_off():
    if _chip is None:
        _request_lines(False)
    else:
        _set_lines(False)
    time.sleep(0.5)
    _release_lines()
