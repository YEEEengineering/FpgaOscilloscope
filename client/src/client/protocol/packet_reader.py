from client.models import StreamingSample, CaptureSample
from typing import NamedTuple

class ParsingResult(NamedTuple):
    streaming_samples : list[StreamingSample]
    capture_samples : list[CaptureSample]

class PacketReader():
    def parsePackets(data: bytes) -> ParsingResult:
        pass

