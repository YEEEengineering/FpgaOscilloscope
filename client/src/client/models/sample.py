from dataclasses import dataclass

FRACTION_BITS = 16
VALUE_BITS = 20

SAMPLE_MIN = -(1 << (VALUE_BITS - 1))
SAMPLE_MAX = (1 << (VALUE_BITS - 1)) - 1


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
