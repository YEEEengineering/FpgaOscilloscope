from client.models import Sample
from client.models.sample import SAMPLE_WORD_BYTES

RX_SYNC_BYTE_VALUE = 0xA5
RX_PACKET_LENGTH = 1 + SAMPLE_WORD_BYTES  # sync byte + sample word


def create_packet(sample: Sample) -> bytes:
    return bytes([RX_SYNC_BYTE_VALUE]) + sample.to_bytes()


def decode_packet(data: bytes) -> Sample:
    if len(data) != RX_PACKET_LENGTH:
        raise ValueError(f"Unexpected packet length. Got {len(data)} bytes, expected {RX_PACKET_LENGTH}.")
    if data[0] != RX_SYNC_BYTE_VALUE:
        raise ValueError(f"Wrong sync byte. Got {data[0]}, expected {RX_SYNC_BYTE_VALUE}.")

    return Sample.from_bytes(bytes(data[1:]))
