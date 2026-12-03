from dataclasses import dataclass

FRACTION_BITS = 16
VALUE_BITS = 20

SAMPLE_MIN = -(1 << (VALUE_BITS - 1))
SAMPLE_MAX = (1 << (VALUE_BITS - 1)) - 1

VALUE_BYTES = 3
SAMPLE_WORD_BYTES = VALUE_BYTES + 1


@dataclass(frozen=True)
class Sample:
    raw: int
    is_capture: bool = False

    """Checks to see if the supplied value was exceeding limits. Is called after the init"""
    def __post_init__(self):
        if not SAMPLE_MIN <= self.raw <= SAMPLE_MAX:
            raise ValueError(f"Sample {self.raw} outside [{SAMPLE_MIN}, {SAMPLE_MAX}].")

    """Converting from a float to Sample"""
    @classmethod
    def from_float(cls, value: float, is_capture: bool = False) -> "Sample":
        return cls(round(value * (1 << FRACTION_BITS)), is_capture)

    """Getting the float value"""
    def get_float(self) -> float:
        return self.raw / (1 << FRACTION_BITS)

    """Getting the bytes value"""
    def to_bytes(self) -> bytes:
        return self.raw.to_bytes(VALUE_BYTES, "big", signed=True) + bytes([self.is_capture])

    """From bytes to Sample."""
    @classmethod
    def from_bytes(cls, data: bytes) -> "Sample":
        if len(data) != SAMPLE_WORD_BYTES:
            raise ValueError(f"Expected {SAMPLE_WORD_BYTES} bytes, got {len(data)}.")
        raw = int.from_bytes(data[:VALUE_BYTES], "big", signed=True)
        return cls(raw, bool(data[VALUE_BYTES]))
