VALUE_BITS = 20
FRACTION_BITS = 16

# Smallest and largest raw fixed point value
FIXED_MIN = -(1 << (VALUE_BITS - 1))
FIXED_MAX = (1 << (VALUE_BITS - 1)) - 1


def fixed_to_float(raw: int) -> float:
    """Converts a raw fixed point value to a float."""
    return raw / (1 << FRACTION_BITS)


def float_to_fixed(value: float) -> int:
    """Converts a float to the nearest raw fixed point value. Raises ValueError if it does not fit."""
    raw = round(value * (1 << FRACTION_BITS))
    if not FIXED_MIN <= raw <= FIXED_MAX:
        raise ValueError(f"Value {value} does not fit in the fixed point format.")
    return raw


def float_range() -> tuple[float, float]:
    """The smallest and largest float the fixed point format can hold."""
    return fixed_to_float(FIXED_MIN), fixed_to_float(FIXED_MAX)
