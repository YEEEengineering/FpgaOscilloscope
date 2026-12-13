# Written by Martin. Claude helped with errors

from client.models import SimulationConfiguration, TriggerMode, Sample, ConfigurationKeys
from client.protocol import decode_configuration_packet
from client.protocol.constants import TX_SYNC_BYTE_VALUE, TX_PACKET_LENGTH, RX_PACKET_LENGTH
from client.protocol.rx_protocol import create_packet
<<<<<<< HEAD
from client.utils import samples_to_seconds, streaming_rate
=======
>>>>>>> 3fd3b87148e9a78ee3af60e5a1863607732d3ff7
from .link import Link
import logging
import math
import time

logger = logging.getLogger(__name__)

class FakeLink(Link):
    _samples_generated : int
    _capture_triggered : bool
    _capture_samples_sent : int
    
    def __init__(self, config: SimulationConfiguration):
        self._config = config
        self._samples_generated = 0
        self._streaming_time = 0.0
        self._capture_time = 0.0
        self._capture_triggered = False;
        self._capture_samples_sent = 0;


    def write(self, data: bytes) -> None:
        while len(data) >= TX_PACKET_LENGTH:
            pos = data.find(TX_SYNC_BYTE_VALUE)

            if pos == -1 or pos > len(data) - TX_PACKET_LENGTH:
                return

            (key, value) = decode_configuration_packet(data[pos:pos + TX_PACKET_LENGTH])
            data = data[pos + TX_PACKET_LENGTH:]
            self._handle_packet(key, value)

    def _handle_packet(self, key: ConfigurationKeys, value: int) -> None:
        if key == ConfigurationKeys.force_trigger:
            self._capture_triggered = True
            self._capture_samples_sent = 0
            self._capture_time = 0.0

    def read(self, max_bytes: int) -> bytes:
        max_number_of_packets = max_bytes // RX_PACKET_LENGTH
        packets = []
        streaming_samples = 0
        start_time = time.monotonic()

        while len(packets) < max_number_of_packets:
            if self._capture_triggered and self._capture_samples_sent < self._config.capture_size:
                sample = Sample.from_float(self._next_sine_value(is_capture=True), is_capture=True)
                self._capture_samples_sent += 1
                if self._capture_samples_sent == self._config.capture_size:
                    self._capture_triggered = False
            else:
                sample = Sample.from_float(self._next_sine_value(is_capture=False), is_capture=False)
                streaming_samples += 1
            packets.append(sample)

        data = b"".join(create_packet(sample) for sample in packets)

        # Only streaming samples are paced. Captures are sent as fast as possible
        rate = streaming_rate(self._config.sample_rate, self._config.decimation_factor)
        time_passed = time.monotonic() - start_time
        remaining_time = samples_to_seconds(streaming_samples, rate) - time_passed

        # If we are too fast, sleep before returning
        if remaining_time > 0:
            time.sleep(remaining_time)

        return data

    def _next_sine_value(self, is_capture: bool) -> float:
        t = self._capture_time if is_capture else self._streaming_time
        value = self._config.simulated_amplitude * math.sin(2 * math.pi * self._config.simulated_frequency * t)

        if is_capture:
            self._capture_time += 1 / self._config.sample_rate
        else:
            self._streaming_time += self._config.decimation_factor / self._config.sample_rate

        self._samples_generated += 1
        return value


    def close(self) -> None:
        pass
