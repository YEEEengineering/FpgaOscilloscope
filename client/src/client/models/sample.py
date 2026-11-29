from typing import NamedTuple

class CaptureSample(NamedTuple):
    value : int
    address : int

class StreamingSample(NamedTuple):
    value : int
