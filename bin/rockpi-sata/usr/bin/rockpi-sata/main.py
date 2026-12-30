#!/usr/bin/env python3

"""Application entry point for the Rock Pi SATA HAT service."""

import configparser
import logging
import subprocess
import queue
import signal
import sys
import threading
import traceback

from config import load_config
from hardware import sata
from hardware.fan import FanController
from system.state import RuntimeState
from system.button import watch_key

logger = logging.getLogger(__name__)
logging.basicConfig(level=logging.INFO, format="%(levelname)s: %(message)s")


class Application:
    def __init__(self):
        self.state = RuntimeState()
        self.config = load_config()
        self.config_lock = threading.RLock()
        self.stop_event = threading.Event()
        self.button_queue = queue.Queue()
        self.display_lock = threading.Lock()
        self.fan = FanController(self.state, self.get_config)
        self.display = None
        try:
            from hardware.oled import OledDisplay

            self.display = OledDisplay(self.state, self.get_config)
        except Exception:
            traceback.print_exc()
            logger.warning("OLED unavailable; continuing without display/button input")

    def get_config(self):
        with self.config_lock:
            return self.config

    def reload_config(self, signum=None, frame=None):
        try:
            updated = load_config()
        except (configparser.Error, OSError, ValueError):
            logger.exception("Configuration reload failed; keeping current settings")
            return
        with self.config_lock:
            self.config = updated
            self.state.config_generation += 1
        logger.info("Configuration reloaded")

    def _action(self, key):
        action = getattr(self.get_config().key, key, "none")
        if action == "slider" and self.display is not None:
            self.display.slider(self.display_lock)
        elif action == "switch":
            enabled = self.state.set_fan_enabled()

            if self.display is not None:
                self.display.fan_mode(enabled, self.display_lock)
        elif action == "reboot":
            subprocess.check_call(["reboot"])
        elif action == "poweroff":
            subprocess.check_call(["poweroff"])

    def _receive_keys(self):
        while not self.stop_event.is_set():
            try:
                key = self.button_queue.get(timeout=0.2)
            except queue.Empty:
                continue
            self._action(key)

    def run(self):
        if len(sys.argv) > 1 and sys.argv[-1] == "off":
            sata.turn_off()
            return
        signal.signal(signal.SIGHUP, self.reload_config)
        sata.turn_on(self.state)
        if self.display is not None:
            self.display.welcome()
            threads = [
                threading.Thread(target=self._receive_keys, daemon=True),
                threading.Thread(
                    target=watch_key,
                    args=(self.button_queue, self.get_config, lambda: self.state.config_generation),
                    daemon=True,
                ),
                threading.Thread(
                    target=self.display.auto_slider, args=(self.display_lock, self.stop_event), daemon=True
                ),
            ]
        else:
            threads = []
        try:
            for thread in threads:
                thread.start()
            self.fan.run(self.stop_event)
        except KeyboardInterrupt:
            if self.display is not None:
                self.display.goodbye()
        finally:
            self.stop_event.set()
            self.fan.turn_off()
            sata.turn_off()


def main():
    Application().run()


if __name__ == "__main__":
    main()
