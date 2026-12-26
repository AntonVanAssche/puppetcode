#!/usr/bin/env python3

"""Compatibility helpers for libgpiod v1 and v2."""

import gpiod

GPIOD_V2 = hasattr(gpiod, "LineSettings")


def gpiochip_path(chip):
    chip = str(chip)
    if chip.startswith("/dev/"):
        return chip
    if chip.startswith("gpiochip"):
        return f"/dev/{chip}"
    return f"/dev/gpiochip{chip}"


def request_input_line(chip_name, line_number, consumer, pull_up=False):
    line_number = int(line_number)
    if GPIOD_V2:
        settings = {"direction": gpiod.line.Direction.INPUT}
        if pull_up:
            settings["bias"] = gpiod.line.Bias.PULL_UP
        chip = gpiod.Chip(gpiochip_path(chip_name))
        request = chip.request_lines(config={line_number: gpiod.LineSettings(**settings)}, consumer=consumer)
        return chip, request
    chip = gpiod.Chip(str(chip_name))
    line = chip.get_line(line_number)
    request = {"consumer": consumer, "type": gpiod.LINE_REQ_DIR_IN}
    if pull_up and hasattr(gpiod, "LINE_REQ_FLAG_BIAS_PULL_UP"):
        request["flags"] = gpiod.LINE_REQ_FLAG_BIAS_PULL_UP
    line.request(**request)
    return chip, line


def read_line(handle, line_number):
    if GPIOD_V2:
        return int(handle.get_value(int(line_number)) == gpiod.line.Value.ACTIVE)
    return handle.get_value()


def release_line(chip, handle):
    try:
        handle.release()
    finally:
        if hasattr(chip, "close"):
            chip.close()
