#!/usr/bin/env python3

"""Mutable process-local state shared by application components."""

from dataclasses import dataclass, field
from threading import RLock


@dataclass
class RuntimeState:
    disks: list[str] = field(default_factory=list)
    page_index: int = -1
    fan_enabled: bool = True
    config_generation: int = 0
    lock: RLock = field(default_factory=RLock, repr=False)

    def next_page(self, page_count: int) -> int:
        with self.lock:
            self.page_index = (self.page_index + 1) % page_count
            return self.page_index

    def set_disks(self, disks: list[str]) -> None:
        with self.lock:
            self.disks = list(disks)

    def get_disks(self) -> list[str]:
        with self.lock:
            return list(self.disks)

    def set_fan_enabled(self, enabled: bool | None = None) -> bool:
        with self.lock:
            self.fan_enabled = (not self.fan_enabled) if enabled is None else enabled
            return self.fan_enabled
