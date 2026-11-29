from client.models import StreamingSample, CaptureSample

class PacketReader():
    def parsePackets(data: bytes) -> tuple[list[StreamingSample], list[CaptureSample]]:
        pass

