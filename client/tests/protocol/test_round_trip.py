# Written by Martin
from client.models import CaptureSample, StreamingSample, TriggerMode
from client.protocol import (
    create_capture_packet,
    create_streaming_packet,
    decode_packet,
    create_trigger_value_packet,
    create_trigger_mode_packet,
    create_reset_packet,
    create_force_trigger_packet,
)

"""Round trip tests for rx, and wire-format tests for tx (the client never decodes tx packets)."""

def test_rx_capture_round_trip():
    sample = CaptureSample(value=-500, address=1234)
    assert decode_packet(create_capture_packet(sample)) == sample


def test_rx_streaming_round_trip():
    sample = StreamingSample(value=-500)
    decoded = decode_packet(create_streaming_packet(sample))
    assert isinstance(decoded, StreamingSample)
    assert decoded == sample


def test_tx_trigger_value():
    assert create_trigger_value_packet(-500) == bytes([0xA5, 0x00, 0xFF, 0xFE, 0x0C])


def test_tx_trigger_mode():
    assert create_trigger_mode_packet(TriggerMode.rising) == bytes([0xA5, 0x01, 0x00, 0x00, 0x00])
    assert create_trigger_mode_packet(TriggerMode.falling) == bytes([0xA5, 0x01, 0x00, 0x00, 0x01])


def test_tx_commands():
    assert create_reset_packet() == bytes([0xA5, 0x02, 0x00, 0x00, 0x00])
    assert create_force_trigger_packet() == bytes([0xA5, 0x03, 0x00, 0x00, 0x00])
