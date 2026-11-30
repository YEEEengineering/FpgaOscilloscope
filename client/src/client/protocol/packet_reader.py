from client.models import StreamingSample, CaptureSample
from typing import NamedTuple

from .rx_protocol import RX_SYNC_BYTE_VALUE, RX_PACKET_LENGTH, decode_packet
from .tx_protocol import TX_SYNC_BYTE_VALUE, TX_PACKET_LENGTH


class ParsingResult(NamedTuple):
    streaming_samples : list[StreamingSample]
    capture_samples : list[CaptureSample]

class PacketReader():

    _buffer : bytearray

    def __init__(self) -> None:
        self._buffer = bytearray()

    def parsePackets(self, data: bytes) -> ParsingResult:
        if data == None:
            raise ValueError("Cannot parse none as byte data.")
        
        self._buffer.extend(data)

        result = ParsingResult([], [])
        while len(self._buffer) >= RX_PACKET_LENGTH:
            pos = self._buffer.find(RX_SYNC_BYTE_VALUE)

            # If the sync bit is not seen, clear the buffer and return result
            if pos == -1:
                self._buffer.clear()
                break

            # If we dont see the complete packet, clear the 
            if pos > len(self._buffer) - RX_PACKET_LENGTH:
                del self._buffer[:pos]
                break
            
            # If we have a valid pos which fits inside the current byte frame
            try:
                packet = decode_packet(self._buffer[pos:pos + RX_PACKET_LENGTH])

            except ValueError as e:
                print(f"Error reading packet: {e}. Skipping packet...")
                del self._buffer[:pos + 1]
                continue
                
            if isinstance(packet, CaptureSample):
                result.capture_samples.append(packet)
            else:
                result.streaming_samples.append(packet)
            self._buffer = self._buffer[pos + RX_PACKET_LENGTH:]
        return result
