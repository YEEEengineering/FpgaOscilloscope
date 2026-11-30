# Written by Martin 
from enum import IntEnum

from client.models import CaptureSample, StreamingSample

RX_SYNC_BYTE_VALUE = 0xA5
VALUE_BYTES = 6
RX_PACKET_LENGTH = 2 + VALUE_BYTES

"""Defines what message types are sent by the FPGA. Internal to the protocol."""
class _MessageType(IntEnum):
    streaming = 0x0
    capture = 0x1


def create_streaming_packet(sample: StreamingSample) -> bytes:
    return _create_packet(_MessageType.streaming, sample.value, 0)

def create_capture_packet(sample: CaptureSample) -> bytes:
    return _create_packet(_MessageType.capture, sample.value, sample.address)

def _create_packet(key: _MessageType, value: int, address: int) -> bytes:
    return bytes([RX_SYNC_BYTE_VALUE, key]) + value.to_bytes(3, "big", signed=True) + address.to_bytes(3, "big", signed=False)

def decode_packet(data: bytes) -> StreamingSample | CaptureSample:
    if len(data) != RX_PACKET_LENGTH:
        raise ValueError(f"Expected packet length. Got {len(data)} bytes, expected {RX_PACKET_LENGTH}.")
    if data[0] != RX_SYNC_BYTE_VALUE:
        raise ValueError(f"Wrong sync byte. Got {data[0]}, expected {RX_SYNC_BYTE_VALUE}.")
    key = _MessageType(data[1])
    value = int.from_bytes(data[2:5], "big", signed=True)
    address = int.from_bytes(data[5:8], "big", signed=False)

    if key == _MessageType.capture:
        return CaptureSample(value=value, address=address)
    return StreamingSample(value=value)
