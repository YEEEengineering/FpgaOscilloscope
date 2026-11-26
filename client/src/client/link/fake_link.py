"""Fake link that simulates the sample stream from the FPGA."""

from client.models import SimulationConfiguration
from .link import Link

class FakeLink(Link):
    def __init__(self, config: SimulationConfiguration):
        self._config = config
        self._sample_index = 0

    def write(self, data: bytes) -> None:
        pass

    def read(self, max_bytes: int) -> bytes:
        pass

    def close(self) -> None:
        pass
