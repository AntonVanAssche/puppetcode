#!/usr/bin/env python3
import os
import re
import time
from pathlib import Path

import misc

pattern = re.compile(r't=(\d+)\n$')
pin = None
cache = {'time': 0, 'dc': 0.999}


class Pwm:
    def __init__(self, chip):
        try:
            int(chip)
            chip = f'pwmchip{chip}'
        except ValueError:
            pass

        function = os.environ.get('PWM_FUN', '1')
        self.path = Path(f'/sys/class/pwm/{chip}/pwm{function}')
        export = Path(f'/sys/class/pwm/{chip}/export')
        if not self.path.exists():
            try:
                export.write_text(function, encoding='utf-8')
            except OSError:
                if not self.path.exists():
                    raise

        self.period_ns = None

    def period_us(self, period):
        self.period_ns = period * 1000
        (self.path / 'enable').write_text('0', encoding='utf-8')
        (self.path / 'duty_cycle').write_text('0', encoding='utf-8')
        (self.path / 'period').write_text(
            str(self.period_ns), encoding='utf-8'
        )

    def enable(self):
        polarity = os.environ.get('POLARITY')
        if polarity:
            (self.path / 'polarity').write_text(polarity, encoding='utf-8')
        (self.path / 'enable').write_text('1', encoding='utf-8')

    def write(self, duty):
        if self.period_ns is None:
            raise RuntimeError('PWM period must be set before writing duty')
        duty = min(max(duty, 0), 1)
        (self.path / 'duty_cycle').write_text(
            str(int(self.period_ns * duty)), encoding='utf-8'
        )


def read_temp():
    cpu_temp = Path('/sys/class/thermal/thermal_zone0/temp')
    with cpu_temp.open(encoding='utf-8') as temp_file:
        cpu = int(temp_file.read().strip()) / 1000.0

    try:
        sensor = next(Path('/sys/bus/w1/devices/').glob('28*/w1_slave'))
    except StopIteration:
        return cpu

    with sensor.open(encoding='utf-8') as sensor_file:
        match = pattern.search(sensor_file.read())
    return max(cpu, int(match.group(1)) / 1000.0) if match else cpu


def get_dc():
    if not misc.conf['run'].value:
        return 0.999

    generation = misc.conf['generation']
    if generation != cache.get('generation') or time.time() - cache['time'] > 60:
        cache['time'] = time.time()
        cache['generation'] = generation
        cache['dc'] = misc.fan_temp2dc(read_temp())

    return cache['dc']


def change_dc(dc):
    if pin is not None and dc != cache.get('output_dc'):
        cache['output_dc'] = dc
        pin.write(dc)


def turn_off():
    misc.conf['run'].value = 0
    change_dc(0.999)


def running(stop_event):
    global pin
    pin = Pwm(os.environ['PWMCHIP'])
    pin.period_us(40)
    pin.enable()

    while not stop_event.is_set():
        change_dc(get_dc())
        stop_event.wait(1)

    change_dc(0.999)


if __name__ == '__main__':
    import threading

    running(threading.Event())
