#!/usr/bin/env python3

"""PWM fan controller and temperature-based duty-cycle policy."""

import os
import re
import time
from pathlib import Path

_PATTERN = re.compile(r"t=(\d+)\n$")


class Pwm:
    def __init__(self, chip):
        try:
            int(chip)
            chip = f"pwmchip{chip}"
        except ValueError:
            pass
        function = os.environ.get("PWM_FUN", "1")
        self.path = Path(f"/sys/class/pwm/{chip}/pwm{function}")
        export = Path(f"/sys/class/pwm/{chip}/export")
        if not self.path.exists():
            try:
                export.write_text(function, encoding="utf-8")
            except OSError:
                if not self.path.exists():
                    raise
        self.period_ns = None

    def period_us(self, period):
        self.period_ns = period * 1000
        (self.path / "enable").write_text("0", encoding="utf-8")
        (self.path / "duty_cycle").write_text("0", encoding="utf-8")
        (self.path / "period").write_text(str(self.period_ns), encoding="utf-8")

    def enable(self):
        polarity = os.environ.get("POLARITY")
        if polarity:
            (self.path / "polarity").write_text(polarity, encoding="utf-8")
        (self.path / "enable").write_text("1", encoding="utf-8")

    def write(self, duty):
        if self.period_ns is None:
            raise RuntimeError("PWM period must be set before writing duty")
        duty = min(max(duty, 0), 1)
        (self.path / "duty_cycle").write_text(str(int(self.period_ns * duty)), encoding="utf-8")


def read_temp():
    cpu_path = Path("/sys/class/thermal/thermal_zone0/temp")
    with cpu_path.open(encoding="utf-8") as file:
        cpu = int(file.read().strip()) / 1000.0
    try:
        sensor = next(Path("/sys/bus/w1/devices/").glob("28*/w1_slave"))
    except StopIteration:
        return cpu
    with sensor.open(encoding="utf-8") as file:
        match = _PATTERN.search(file.read())
    return max(cpu, int(match.group(1)) / 1000.0) if match else cpu


class FanController:
    def __init__(self, state, config_provider):
        self.state = state
        self.config_provider = config_provider
        self.pin = None
        self.cached_generation = -1
        self.cached_at = 0
        self.cached_duty = 0.999
        self.output_duty = None

    def duty_cycle(self):
        if not self.state.fan_enabled:
            return 0.999
        generation = self.state.config_generation
        if generation != self.cached_generation or time.time() - self.cached_at > 60:
            self.cached_at = time.time()
            self.cached_generation = generation
            temp = read_temp()
            fan = self.config_provider().fan
            levels = ((fan.lv3, 0), (fan.lv2, 0.25), (fan.lv1, 0.5), (fan.lv0, 0.75))
            self.cached_duty = next((duty for threshold, duty in levels if temp >= threshold), 0.999)
        return self.cached_duty

    def change_duty(self, duty):
        if self.pin is not None and duty != self.output_duty:
            self.output_duty = duty
            self.pin.write(duty)

    def turn_off(self):
        self.state.set_fan_enabled(False)
        self.change_duty(0.999)

    def run(self, stop_event):
        self.pin = Pwm(os.environ["PWMCHIP"])
        self.pin.period_us(40)
        self.pin.enable()
        while not stop_event.is_set():
            self.change_duty(self.duty_cycle())
            stop_event.wait(1)
        self.change_duty(0.999)
