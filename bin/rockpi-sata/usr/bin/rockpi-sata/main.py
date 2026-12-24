#!/usr/bin/env python3
import queue
import sys
import threading
import traceback

import fan
import misc

try:
    import oled
    top_board = True
except Exception:
    traceback.print_exc()
    top_board = False

q = queue.Queue()
lock = threading.Lock()

action = {
    'none': lambda: 'nothing',
    'slider': lambda: oled.slider(lock),
    'switch': lambda: misc.fan_switch(),
    'reboot': lambda: misc.check_call('reboot'),
    'poweroff': lambda: misc.check_call('poweroff'),
}


def receive_key(q):
    while True:
        func = misc.get_func(q.get())
        action[func]()


def main():
    if len(sys.argv) > 1 and sys.argv[-1] == 'off':
        misc.disk_turn_off()
        return

    misc.disk_turn_on()
    if top_board:
        oled.welcome()

    stop_event = threading.Event()
    threads = []

    if top_board:
        threads.extend([
            threading.Thread(target=receive_key, args=(q,), daemon=True),
            threading.Thread(target=misc.watch_key, args=(q,), daemon=True),
            threading.Thread(target=oled.auto_slider, args=(lock,), daemon=True),
        ])

    try:
        for thread in threads:
            thread.start()
        fan.running(stop_event)
    except KeyboardInterrupt:
        if top_board:
            oled.goodbye()
    finally:
        stop_event.set()
        fan.turn_off()
        misc.disk_turn_off()


if __name__ == '__main__':
    main()
