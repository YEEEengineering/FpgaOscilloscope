"""Fake link that simulates the sample stream from the FPGA."""

from client.models import SimulationConfiguration, TriggerMode
from client.protocol import TX_SYNC_BYTE_VALUE, TX_PACKET_LENGTH, decode_configuration_packet, ConfigurationKeys
from .link import Link
import logging

logger = logging.getLogger(__name__)

class FakeLink(Link):
    _samples_generated : int
    _capture_triggered : bool
    _capture_samples_sent : int
    
    def __init__(self, config: SimulationConfiguration):
        self._config = config
        self._samples_generated = 0
        self._capture_triggered = False;
        self._capture_samples_sent = 0;


    def write(self, data: bytes) -> None:
        while len(data) >= TX_PACKET_LENGTH:
            pos = self._buffer.find(TX_SYNC_BYTE_VALUE)

            if pos == -1 or pos > len(self._buffer) - TX_PACKET_LENGTH:
                return

            (key, value) = decode_configuration_packet(self._buffer[pos:pos + TX_PACKET_LENGTH])
            self._handle_packet(key, value)

    def _handle_packet(self, key: ConfigurationKeys, value: int) -> None:
        match key:
            case ConfigurationKeys.trigger_value:
                self._trigger_value = value
            case ConfigurationKeys.trigger_mode:
                self._trigger_mode = TriggerMode(value)
            case ConfigurationKeys.reset:
                self._samples_generated = 0
                self._capture_triggered = False
                self._capture_samples_sent = 0
            case ConfigurationKeys.force_trigger:
                self._capture_triggered = True
                self._capture_tri

    def read(self, max_bytes: int) -> bytes:
        if 
        pass

    def close(self) -> None:
        pass
