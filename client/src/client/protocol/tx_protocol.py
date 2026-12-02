# Written by Martin
from enum import IntEnum
from client.models import TriggerMode

"""Constants for the protocol"""
TX_SYNC_BYTE_VALUE = 0xA5
VALUE_BYTES = 3
TX_PACKET_LENGTH = 2 + VALUE_BYTES

"""Defines what keys are used for config. These must match those in fpga/config_registers"""
class _ConfigurationKeys(IntEnum):
    trigger_value = 0x0
    trigger_mode = 0x1
    reset = 0x2
    force_trigger = 0x3

"""Values for the trigger mode. These must match those in fpga/config_registers"""
_TRIGGER_MODE_VALUES: dict[TriggerMode, int] = {
    TriggerMode.rising: 0x0,
    TriggerMode.falling: 0x1,
}

"""Sets the trigger value. Int must be in the 20bit fixed point format."""
def create_trigger_value_packet(value: int) -> bytes:
    return _create_configuration_packet(_ConfigurationKeys.trigger_value, value)

"""Sets which edge the trigger fires on"""
def create_trigger_mode_packet(mode: TriggerMode) -> bytes:
    return _create_configuration_packet(_ConfigurationKeys.trigger_mode, _TRIGGER_MODE_VALUES[mode])

"""Resets the FPGA"""
def create_reset_packet() -> bytes:
    return _create_configuration_packet(_ConfigurationKeys.reset, 0)

"""Forces a trigger regardless of the signal"""
def create_force_trigger_packet() -> bytes:
    return _create_configuration_packet(_ConfigurationKeys.force_trigger, 0)

"""Method for creating the configuration packet"""
def _create_configuration_packet(key: _ConfigurationKeys, value: int) -> bytes:
    return bytes([TX_SYNC_BYTE_VALUE, key]) + value.to_bytes(VALUE_BYTES, "big", signed=True)

"""Method for decoding a received configuration packet"""
def _decode_configuration_packet(data: bytes) -> tuple[_ConfigurationKeys, int]:
    if len(data) != TX_PACKET_LENGTH:
        raise ValueError(f"Expected packet length. Got {len(data)} bytes, expected {TX_PACKET_LENGTH}.")
    if data[0] != TX_SYNC_BYTE_VALUE:
        raise ValueError(f"Wrong sync byte. Got {data[0]}, expected {TX_SYNC_BYTE_VALUE}.")
    
    key = _ConfigurationKeys(data[1])
    value = int.from_bytes(data[2:], "big", signed=True)
    return key, value
