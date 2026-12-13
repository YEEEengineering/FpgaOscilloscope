from dataclasses import dataclass
from client.utils import FIXED_MIN, FIXED_MAX, fixed_to_float, float_to_fixed


@dataclass(frozen=True)
class Sample:
    raw: int
    is_capture: bool = False

    """Checks to see if the supplied value was exceeding limits. Is called after the init"""
    def __post_init__(self):
        if not FIXED_MIN <= self.raw <= FIXED_MAX:
            raise ValueError(f"Sample {self.raw} outside [{FIXED_MIN}, {FIXED_MAX}].")

    """Converting from a float to Sample"""
    @classmethod
    def from_float(cls, value: float, is_capture: bool = False) -> "Sample":
        return cls(float_to_fixed(value), is_capture)

    """Getting the float value"""
    def get_float(self) -> float:
        return fixed_to_float(self.raw)
