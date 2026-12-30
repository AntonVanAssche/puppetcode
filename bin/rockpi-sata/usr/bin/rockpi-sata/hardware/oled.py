#!/usr/bin/env python3

"""OLED rendering and page navigation."""

import os
import time
from pathlib import Path
import adafruit_ssd1306
import board
import busio
import digitalio
from PIL import Image, ImageDraw, ImageFont
from system import metrics


class OledDisplay:
    def __init__(self, state, config_provider):
        self.state = state
        self.config_provider = config_provider
        bundled_font = Path(__file__).resolve().parent.parent / "fonts" / "DejaVuSansMono-Bold.ttf"
        system_font = Path("/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf")
        font_path = bundled_font if bundled_font.is_file() else system_font
        if font_path.is_file():
            self.font = {size: ImageFont.truetype(str(font_path), size) for size in (10, 11, 12, 14)}
        else:
            self.font = {size: ImageFont.load_default() for size in (10, 11, 12, 14)}
        reset = getattr(board.pin, os.environ["OLED_RESET"])
        scl = getattr(board.pin, os.environ["SCL"])
        sda = getattr(board.pin, os.environ["SDA"])
        i2c = busio.I2C(scl, sda)
        self.display = adafruit_ssd1306.SSD1306_I2C(128, 32, i2c, reset=digitalio.DigitalInOut(reset))
        self.display.fill(0)
        self.display.show()
        self.image = Image.new("1", (self.display.width, self.display.height))
        self.draw = ImageDraw.Draw(self.image)
        self._message_until = 0.0

    def _show(self):
        image = self.image.rotate(180) if self.config_provider().oled.rotate else self.image
        self.display.image(image)
        self.display.write_framebuf()
        self.draw.rectangle((0, 0, self.display.width, self.display.height), outline=0, fill=0)

    def welcome(self):
        self.draw.text((0, 0), "ROCK Pi SATA HAT", font=self.font[14], fill=255)
        self.draw.text((32, 16), "loading...", font=self.font[12], fill=255)
        self._show()

    def goodbye(self):
        self.draw.text((32, 8), "Good Bye ~", font=self.font[14], fill=255)
        self._show()
        time.sleep(2)
        self._show()

    def fan_mode(self, enabled, lock, duration=2.5):
        mode = "auto" if enabled else "off"
        with lock:
            self._message_until = time.monotonic() + duration
            label = f"Fan mode: {mode}"
            self.draw.text(
                (0, 0),
                label,
                font=self.font[11],
                fill=255,
            )
            self._show()

    def _disk_pages(self, config):
        rows = metrics.get_disk_info(config)
        # Three compact rows fit on the 128x32 display. More mountpoints
        # automatically become additional pages in the normal page rotation.
        pages = []
        for offset in range(0, len(rows), 3):
            page_rows = rows[offset : offset + 3]
            page = []
            for index, (mountpoint, usage) in enumerate(page_rows):
                y = (-2, 10, 21)[index]
                label = f"{mountpoint}: {usage}"
                page.append(
                    {
                        "xy": (0, y),
                        "text": label,
                        "fill": 255,
                        "font": self.font[11],
                    }
                )
            pages.append(page)
        return pages or [
            [
                {
                    "xy": (0, 2),
                    "text": "No mountpoints",
                    "fill": 255,
                    "font": self.font[12],
                }
            ]
        ]

    def _pages(self):
        config = self.config_provider()
        pages = {
            0: [
                {"xy": (0, -2), "text": metrics.get_info("up"), "fill": 255, "font": self.font[11]},
                {"xy": (0, 10), "text": metrics.get_cpu_temp(config), "fill": 255, "font": self.font[11]},
                {"xy": (0, 21), "text": metrics.get_info("ip"), "fill": 255, "font": self.font[11]},
            ],
            1: [
                {"xy": (0, 2), "text": metrics.get_info("cpu"), "fill": 255, "font": self.font[12]},
                {"xy": (0, 18), "text": metrics.get_info("men"), "fill": 255, "font": self.font[12]},
            ],
        }
        for index, page in enumerate(self._disk_pages(config), start=2):
            pages[index] = page
        return pages

    def slider(self, lock):
        with lock:
            if time.monotonic() < self._message_until:
                return
            pages = self._pages()
            page_index = self.state.next_page(len(pages))
            for item in pages[page_index]:
                self.draw.text(**item)
            self._show()

    def auto_slider(self, lock, stop_event):
        self.slider(lock)
        next_page_at = time.monotonic() + self.config_provider().slider.time
        while not stop_event.wait(0.1):
            now = time.monotonic()
            with lock:
                message_until = self._message_until
                if message_until and now >= message_until:
                    self._message_until = 0.0
                    restore_page = True
                else:
                    restore_page = False
            if message_until and not restore_page:
                continue
            if restore_page:
                self.slider(lock)
                next_page_at = time.monotonic() + self.config_provider().slider.time
                continue
            config = self.config_provider()
            if config.slider.auto and now >= next_page_at:
                self.slider(lock)
                next_page_at = now + config.slider.time
