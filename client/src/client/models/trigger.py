from enum import Enum, auto

class TriggerMode(Enum):
    """Which edge of the signal the trigger fires on."""
    rising = auto()
    falling = auto()
