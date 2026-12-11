from enum import IntEnum

class ConfigurationKeys(IntEnum):
    """Defines what keys are used for config. These must match those in fpga/config_registers"""
    trigger_value = 0x0
    trigger_mode = 0x1
    reset = 0x2
    force_trigger = 0x3
    trigger_enabled = 0x4
