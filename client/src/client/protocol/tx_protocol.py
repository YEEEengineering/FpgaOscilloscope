# Written by Martin
from client.models import TriggerMode, ConfigurationKeys
from .constants import TX_SYNC_BYTE_VALUE, TX_PACKET_LENGTH, VALUE_BYTES

"""Sets the trigger value. Int must be in the 20bit fixed point format."""
def create_trigger_value_packet(value: int) -> bytes:
    return _create_configuration_packet(ConfigurationKeys.trigger_value, value)

"""Sets which edge the trigger fires on"""
def create_trigger_mode_packet(mode: TriggerMode) -> bytes:
    return _create_configuration_packet(ConfigurationKeys.trigger_mode, mode)

"""Resets the FPGA"""
def create_reset_packet() -> bytes:
    return _create_configuration_packet(ConfigurationKeys.reset, 0)

"""Forces a trigger regardless of the signal"""
def create_force_trigger_packet() -> bytes:
    return _create_configuration_packet(ConfigurationKeys.force_trigger, 0)

def create_trigger_enabled_packet(value: bool) -> bytes:
    return _create_configuration_packet(ConfigurationKeys.trigger_enabled, int(value))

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
