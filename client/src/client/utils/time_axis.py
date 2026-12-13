"""Conversion between sample counts and time"""
import numpy


def streaming_rate(sample_rate: float, decimation_factor: int) -> float:
    """Rate of the streamed samples (samples per second), after decimation."""
    return sample_rate / decimation_factor


def samples_to_seconds(count: int, rate: float) -> float:
    """How long it takes to collect count samples at the given rate."""
    return count / rate


def time_axis(count: int, rate: float) -> numpy.ndarray:
    """The time in seconds of each sample, starting at 0."""
    return numpy.arange(count) / rate
