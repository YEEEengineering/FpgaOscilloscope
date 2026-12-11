from client.models import Sample
from .constants import RX_SYNC_BYTE_VALUE, RX_PACKET_LENGTH
from .rx_protocol import decode_packet
import logging

logger = logging.getLogger(__name__)


class PacketReader():
    _buffer : bytearray

    def __init__(self) -> None:
        self._buffer = bytearray()

    def parsePackets(self, data: bytes) -> list[Sample]:
        if data == None:
            raise ValueError("Cannot parse none as byte data.")
        
        self._buffer.extend(data)

        result = list()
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
                logger.warning(f"Error reading packet: {e}. Skipping packet...")
                del self._buffer[:pos + 1]
                continue

            result.append(packet)

            # Move the buffer forward
            self._buffer = self._buffer[pos + RX_PACKET_LENGTH:]
        return result
