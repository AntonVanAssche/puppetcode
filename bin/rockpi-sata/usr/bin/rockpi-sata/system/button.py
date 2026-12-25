#!/usr/bin/env python3

"""Button input sampling and click/hold gesture recognition."""

import re
import time
import os
from hardware.gpio import request_input_line, read_line, release_line


def read_key(config_provider, generation_provider):
    chip_name = os.environ["BUTTON_CHIP"]
    line_number = int(os.environ["BUTTON_LINE"])
    chip, line = request_input_line(chip_name, line_number, "hat_button", pull_up=True)
    samples = ""
    seen_generation = None
    try:
        while True:
            generation = generation_provider()
            if generation != seen_generation:
                settings = config_provider()
                size = max(1, int(settings.time.press * 10))
                wait = max(1, int(settings.time.twice * 10))
                patterns = {
                    "click": re.compile(r"1+0+1{%d,}" % wait),
                    "twice": re.compile(r"1+0+1+0+1{3,}"),
                    "press": re.compile(r"1+0{%d,}" % size),
                }
                seen_generation = generation
            samples = samples[-size:] + str(read_line(line, line_number))
            for key, pattern in patterns.items():
                if pattern.match(samples):
                    return key
            time.sleep(0.1)
    finally:
        release_line(chip, line)


def watch_key(output_queue, config_provider, generation_provider):
    while True:
        output_queue.put(read_key(config_provider, generation_provider))
