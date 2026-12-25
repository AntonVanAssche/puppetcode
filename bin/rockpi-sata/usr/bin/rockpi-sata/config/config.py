#!/usr/bin/env python3

"""Typed configuration loading for the Rock Pi SATA HAT."""

from configparser import ConfigParser
from dataclasses import dataclass
from pathlib import Path

CONFIG_FILE = Path("/etc/rockpi-sata.conf")
VALID_ACTIONS = {"none", "slider", "switch", "reboot", "poweroff"}


@dataclass(frozen=True)
class FanConfig:
    lv0: float = 35.0
    lv1: float = 40.0
    lv2: float = 45.0
    lv3: float = 50.0


@dataclass(frozen=True)
class KeyConfig:
    click: str = "slider"
    twice: str = "switch"
    press: str = "none"


@dataclass(frozen=True)
class TimeConfig:
    twice: float = 0.7
    press: float = 1.8


@dataclass(frozen=True)
class SliderConfig:
    auto: bool = True
    time: float = 10.0


@dataclass(frozen=True)
class OledConfig:
    rotate: bool = False
    f_temp: bool = False


@dataclass(frozen=True)
class MountConfig:
    paths: tuple[str, ...] = ("/",)


@dataclass(frozen=True)
class Config:
    fan: FanConfig
    key: KeyConfig
    time: TimeConfig
    slider: SliderConfig
    oled: OledConfig
    mounts: MountConfig


def load_config(filename: Path = CONFIG_FILE) -> Config:
    """Load a complete candidate configuration; never mutate live settings."""
    parser = ConfigParser()
    parser.read(filename, encoding="utf-8")
    config = Config(
        fan=FanConfig(
            lv0=parser.getfloat("fan", "lv0", fallback=35.0),
            lv1=parser.getfloat("fan", "lv1", fallback=40.0),
            lv2=parser.getfloat("fan", "lv2", fallback=45.0),
            lv3=parser.getfloat("fan", "lv3", fallback=50.0),
        ),
        key=KeyConfig(
            click=parser.get("key", "click", fallback="slider"),
            twice=parser.get("key", "twice", fallback="switch"),
            press=parser.get("key", "press", fallback="none"),
        ),
        time=TimeConfig(
            twice=parser.getfloat("time", "twice", fallback=0.7),
            press=parser.getfloat("time", "press", fallback=1.8),
        ),
        slider=SliderConfig(
            auto=parser.getboolean("slider", "auto", fallback=True),
            time=parser.getfloat("slider", "time", fallback=10.0),
        ),
        oled=OledConfig(
            rotate=parser.getboolean("oled", "rotate", fallback=False),
            f_temp=parser.getboolean("oled", "f-temp", fallback=False),
        ),
        mounts=MountConfig(
            paths=tuple(
                dict.fromkeys(
                    path.strip() for path in parser.get("mounts", "paths", fallback="/").split(",") if path.strip()
                )
            ),
        ),
    )
    validate_config(config)
    return config


def validate_config(config: Config) -> None:
    fan = config.fan
    if not config.mounts.paths:
        raise ValueError("At least one mount path must be configured")
    for path in config.mounts.paths:
        if not path.startswith("/"):
            raise ValueError(f"Mount paths must be absolute: {path!r}")
        if "\x00" in path:
            raise ValueError("Mount paths must not contain NUL characters")
    if not fan.lv0 <= fan.lv1 <= fan.lv2 <= fan.lv3:
        raise ValueError("Fan thresholds must be in ascending order")
    for action in (config.key.click, config.key.twice, config.key.press):
        if action not in VALID_ACTIONS:
            raise ValueError(f"Invalid key action {action!r}; expected one of: " + ", ".join(sorted(VALID_ACTIONS)))
    if config.time.twice < 0.1 or config.time.press < 0.1:
        raise ValueError("Key timing values must be at least 0.1 seconds")
    if config.slider.time <= 0:
        raise ValueError("Slider interval must be greater than zero")
