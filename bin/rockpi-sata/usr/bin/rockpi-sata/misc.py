#!/usr/bin/env python3
import re
import os
import subprocess
import time
import multiprocessing as mp
from collections import defaultdict
from configparser import ConfigParser

import gpiod

cmds = {
    'blk': "lsblk | awk '{print $1}'",
    'up': "echo Uptime: `uptime | sed 's/.*up \\([^,]*\\), .*/\\1/'`",
    'temp': "cat /sys/class/thermal/thermal_zone0/temp",
    'ip': "hostname -I | awk '{printf \"IP %s\", $1}'",
    'cpu': "uptime | awk '{printf \"CPU Load: %.2f\", $(NF-2)}'",
    'men': "free -m | awk 'NR==2{printf \"Mem: %s/%sMB\", $3,$2}'",
    'disk': "df -h | awk '$NF==\"/\"{printf \"Disk: %d/%dGB %s\", $3,$2,$5}'"
}

GPIOD_V2 = hasattr(gpiod, 'LineSettings')
SATA_CHIP = None
SATA_REQUEST = None
SATA_LINES = []
DISK_INFO_CACHE = {}


def gpiochip_path(chip):
    chip = str(chip)
    if chip.startswith('/dev/'):
        return chip
    if chip.startswith('gpiochip'):
        return f'/dev/{chip}'
    return f'/dev/gpiochip{chip}'


def request_input_line(chip_name, line_number, consumer, pull_up=False):
    line_number = int(line_number)
    if GPIOD_V2:
        settings = {'direction': gpiod.line.Direction.INPUT}
        if pull_up:
            settings['bias'] = gpiod.line.Bias.PULL_UP
        chip = gpiod.Chip(gpiochip_path(chip_name))
        request = chip.request_lines(
            config={line_number: gpiod.LineSettings(**settings)},
            consumer=consumer,
        )
        return chip, request

    chip = gpiod.Chip(str(chip_name))
    line = chip.get_line(line_number)
    request = {'consumer': consumer, 'type': gpiod.LINE_REQ_DIR_IN}
    if pull_up and hasattr(gpiod, 'LINE_REQ_FLAG_BIAS_PULL_UP'):
        request['flags'] = gpiod.LINE_REQ_FLAG_BIAS_PULL_UP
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
        if hasattr(chip, 'close'):
            chip.close()


def _request_sata_lines(value):
    global SATA_CHIP, SATA_REQUEST, SATA_LINES

    chip_name = os.environ['SATA_CHIP']
    line1 = int(os.environ['SATA_LINE_1'])
    line2 = int(os.environ['SATA_LINE_2'])

    if GPIOD_V2:
        chip = gpiod.Chip(gpiochip_path(chip_name))
        settings = gpiod.LineSettings(direction=gpiod.line.Direction.OUTPUT)
        gpio_value = gpiod.line.Value.ACTIVE if value else gpiod.line.Value.INACTIVE
        request = chip.request_lines(
            config={(line1, line2): settings},
            consumer='sata_power',
            output_values={line1: gpio_value, line2: gpio_value},
        )
        SATA_CHIP, SATA_REQUEST = chip, request
        SATA_LINES = []
        return

    chip = gpiod.Chip(str(chip_name))
    lines = []
    try:
        for line_number in (line1, line2):
            line = chip.get_line(line_number)
            line.request(consumer='sata_power', type=gpiod.LINE_REQ_DIR_OUT)
            lines.append(line)
            line.set_value(value)
    except Exception:
        for line in lines:
            line.release()
        chip.close()
        raise

    SATA_CHIP, SATA_REQUEST, SATA_LINES = chip, None, lines


def _set_sata_lines(value):
    if SATA_REQUEST is not None:
        gpio_value = gpiod.line.Value.ACTIVE if value else gpiod.line.Value.INACTIVE
        for line_number in (
            int(os.environ['SATA_LINE_1']),
            int(os.environ['SATA_LINE_2']),
        ):
            SATA_REQUEST.set_value(line_number, gpio_value)
        return

    for line in SATA_LINES:
        line.set_value(value)


def _release_sata_lines():
    global SATA_CHIP, SATA_REQUEST, SATA_LINES
    if SATA_REQUEST is not None:
        SATA_REQUEST.release()
    for line in SATA_LINES:
        line.release()
    if SATA_CHIP is not None and hasattr(SATA_CHIP, 'close'):
        SATA_CHIP.close()
    SATA_CHIP, SATA_REQUEST, SATA_LINES = None, None, []


def disk_turn_on():
    blk1 = get_blk()
    _request_sata_lines(1)
    time.sleep(0.5)
    wait_blk(10)
    blk2 = get_blk()
    conf['disk'] = sorted(set(blk2) - set(blk1))


def disk_turn_off():
    if SATA_CHIP is None:
        _request_sata_lines(0)
    else:
        _set_sata_lines(0)
    time.sleep(0.5)
    _release_sata_lines()


def check_output(cmd):
    return subprocess.check_output(cmd, shell=True).decode().strip()


def check_call(cmd):
    return subprocess.check_call(cmd, shell=True)


def wait_blk(t1=10):
    t = 0
    while t <= t1:
        try:
            check_call('lsblk /dev/sda > /dev/null 2>&1')
            check_call('lsblk /dev/sdb > /dev/null 2>&1')
            check_call('lsblk /dev/sdc > /dev/null 2>&1')
            check_call('lsblk /dev/sdd > /dev/null 2>&1')
        except Exception:
            time.sleep(0.1)
            t += 0.1
            continue
        else:
            time.sleep(0.5)
            break


def get_blk():
    return check_output(cmds['blk']).strip().split('\n')


def get_info(s):
    return check_output(cmds[s])


def get_cpu_temp():
    t = float(get_info('temp')) / 1000
    if conf['oled']['f-temp']:
        temp = "CPU Temp: {:.0f}°F".format(t * 1.8 + 32)
    else:
        temp = "CPU Temp: {:.1f}°C".format(t)
    return temp


def read_conf():
    conf = defaultdict(dict)
    cfg = ConfigParser()
    cfg.read('/etc/rockpi-sata.conf')
    conf['fan']['lv0'] = cfg.getfloat('fan', 'lv0', fallback=35)
    conf['fan']['lv1'] = cfg.getfloat('fan', 'lv1', fallback=40)
    conf['fan']['lv2'] = cfg.getfloat('fan', 'lv2', fallback=45)
    conf['fan']['lv3'] = cfg.getfloat('fan', 'lv3', fallback=50)
    conf['key']['click'] = cfg.get('key', 'click', fallback='slider')
    conf['key']['twice'] = cfg.get('key', 'twice', fallback='switch')
    conf['key']['press'] = cfg.get('key', 'press', fallback='none')
    conf['time']['twice'] = cfg.getfloat('time', 'twice', fallback=0.7)
    conf['time']['press'] = cfg.getfloat('time', 'press', fallback=1.8)
    conf['slider']['auto'] = cfg.getboolean('slider', 'auto', fallback=True)
    conf['slider']['time'] = cfg.getfloat('slider', 'time', fallback=10)
    conf['oled']['rotate'] = cfg.getboolean('oled', 'rotate', fallback=False)
    conf['oled']['f-temp'] = cfg.getboolean('oled', 'f-temp', fallback=False)

    return conf


def read_key(pattern, size):
    chip_name = os.environ['BUTTON_CHIP']
    line_number = int(os.environ['BUTTON_LINE'])
    chip, line = request_input_line(
        chip_name, line_number, 'hat_button', pull_up=True
    )
    s = ''
    try:
        while True:
            s = s[-size:] + str(read_line(line, line_number))
            for key, value in pattern.items():
                if value.match(s):
                    return key
            time.sleep(0.1)
    finally:
        release_line(chip, line)


def watch_key(q=None):
    size = int(conf['time']['press'] * 10)
    wait = int(conf['time']['twice'] * 10)
    pattern = {
        'click': re.compile(r'1+0+1{%d,}' % wait),
        'twice': re.compile(r'1+0+1+0+1{3,}'),
        'press': re.compile(r'1+0{%d,}' % size),
    }

    while True:
        q.put(read_key(pattern, size))


def get_disk_info(cache=None):
    if cache is None:
        cache = DISK_INFO_CACHE
    if not cache.get('time') or time.time() - cache['time'] > 30:
        info = {}
        cmd = "df -h | awk '$NF==\"/\"{printf \"%s\", $5}'"
        info['root'] = check_output(cmd)
        for x in conf['disk']:
            cmd = "df -Bg | awk '$1==\"/dev/{}\" {{printf \"%s\", $5}}'".format(x)
            info[x] = check_output(cmd)
        cache['info'] = list(zip(*info.items()))
        cache['time'] = time.time()

    return cache['info']


def slider_next(pages):
    conf['idx'].value += 1
    return pages[conf['idx'].value % len(pages)]


def slider_sleep():
    time.sleep(conf['slider']['time'])


def fan_temp2dc(t):
    lv2dc = {'lv3': 0, 'lv2': 0.25, 'lv1': 0.5, 'lv0': 0.75}
    for lv, dc in lv2dc.items():
        if t >= conf['fan'][lv]:
            return dc
    return 0.999


def fan_switch():
    conf['run'].value = not(conf['run'].value)


def get_func(key):
    return conf['key'].get(key, 'none')


def open_w1_i2c():
    config_path = next(
        (path for path in ('/boot/firmware/config.txt', '/boot/config.txt')
         if os.path.isfile(path)),
        None,
    )
    if config_path is None:
        raise FileNotFoundError('Could not find the Raspberry Pi config.txt')

    with open(config_path, 'r', encoding='utf-8') as config_file:
        lines = config_file.read().splitlines()

    required = (
        'dtparam=i2c_arm=on',
        'dtoverlay=w1-gpio',
        'dtoverlay=pwm,pin=13,func=4',
    )
    missing = [
        setting for setting in required
        if not any(line.strip() == setting for line in lines)
    ]
    if missing:
        lines.extend(['', '[all]', *missing])
        with open(config_path, 'w', encoding='utf-8') as config_file:
            config_file.write('\n'.join(lines) + '\n')


conf = {'disk': [], 'idx': mp.Value('d', -1), 'run': mp.Value('d', 1)}
conf.update(read_conf())


if __name__ == '__main__':
    import sys

    if len(sys.argv) > 1 and sys.argv[-1] == 'open_w1_i2c':
        open_w1_i2c()
