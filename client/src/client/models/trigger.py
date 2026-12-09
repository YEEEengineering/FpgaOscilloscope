from enum import IntEnum

class TriggerMode(IntEnum):
    """Which edge of the signal the trigger fires on."""
    rising = 0x0
    falling = 0x1
