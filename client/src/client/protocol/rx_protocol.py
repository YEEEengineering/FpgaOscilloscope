# Written by Martin 
from enum import IntEnum

SYNC_BYTE_VALUE = 0xA5
VALUE_BYTES = 6
PACKET_LENGTH = 2 + VALUE_BYTES

"""Defines what keys are used for config. These must match those in fpga/config_registers"""
class MessageType(IntEnum):
    streaming = 0x0
    capture = 0x1


def create_streaming_packet(sample: int) -> bytes:
    return _create_packet(MessageType.streaming, sample, 0)

def create_capture_packet(sample: int, address: int) -> bytes:
    return _create_packet(MessageType.capture, sample, address)

def _create_packet(key: MessageType, sample: int, address: int) -> bytes:
    return bytes([SYNC_BYTE_VALUE, key]) + sample.to_bytes(3, "big", signed=True) + address.to_bytes(3, "big", signed=False)

def decode_configuration_packet(data: bytes) -> tuple[MessageType, int, int]:
    if len(data) != PACKET_LENGTH:
        raise ValueError(f"Expected packet length. Got {len(data)} bytes, expected {PACKET_LENGTH}.")
    if data[0] != SYNC_BYTE_VALUE:
        raise ValueError(f"Wrong sync byte. Got {data[0]}, expected {SYNC_BYTE_VALUE}.")
    key = MessageType(data[1])
    sample = int.from_bytes(data[2:5], "big", signed=True)
    address = int.from_bytes(data[5:8], "big", signed=False)
    return key, sample, address




