# Written by Martin
from enum import IntEnum

"""Constants for the protocol"""
TX_SYNC_BYTE_VALUE = 0xA5
VALUE_BYTES = 3
TX_PACKET_LENGTH = 2 + VALUE_BYTES 

"""Defines what keys are used for config. These must match those in fpga/config_registers"""
class ConfigurationKeys(IntEnum):
    trigger_value = 0x0
    trigger_mode = 0x1
    reset = 0x2
    force_trigger = 0x3

"""What trigger mode to use"""
class TriggerMode(IntEnum):
    rising_trigger = 0x0
    falling_trigger = 0x1

"""Method for crating configuration packets"""
def create_configuration_packet(key: ConfigurationKeys, value: int) -> bytes:
    return _create_configuration_packet(key, value)

"""Method for sending commands (reset, force, etc.)"""
def create_command_packet(key: ConfigurationKeys) -> bytes:
    return _create_configuration_packet(key, 0)

"""Method for creating the configuration packet"""
def _create_configuration_packet(key: ConfigurationKeys, value: int) -> bytes:
    return bytes([TX_SYNC_BYTE_VALUE, key]) + value.to_bytes(VALUE_BYTES, "big", signed=True)

"""Method for decoding a received configuration packet"""
def decode_configuration_packet(data: bytes) -> tuple[ConfigurationKeys, int]:
    if len(data) != TX_PACKET_LENGTH:
        raise ValueError(f"Expected packet length. Got {len(data)} bytes, expected {TX_PACKET_LENGTH}.")
    if data[0] != TX_SYNC_BYTE_VALUE:
        raise ValueError(f"Wrong sync byte. Got {data[0]}, expected {TX_SYNC_BYTE_VALUE}.")
    key = ConfigurationKeys(data[1])
    value = int.from_bytes(data[2:], "big", signed=True)
    return key, value

