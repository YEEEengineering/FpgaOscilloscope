from client.models import Sample
from .constants import RX_SYNC_BYTE_VALUE, RX_PACKET_LENGTH, SAMPLE_WORD_BYTES, VALUE_BYTES

"""Converts a sample to its 4 byte word: capture flag followed by the value"""
def sample_to_bytes(sample: Sample) -> bytes:
    return bytes([sample.is_capture]) + sample.raw.to_bytes(VALUE_BYTES, "big", signed=True)


"""Converts a 4 byte word (capture flag followed by the value) to a sample"""
def sample_from_bytes(data: bytes) -> Sample:
    if len(data) != SAMPLE_WORD_BYTES:
        raise ValueError(f"Expected {SAMPLE_WORD_BYTES} bytes, got {len(data)}.")
    raw = int.from_bytes(data[1:VALUE_BYTES + 1], "big", signed=True)
    return Sample(raw, bool(data[0]))


def create_packet(sample: Sample) -> bytes:
    return bytes([RX_SYNC_BYTE_VALUE]) + sample_to_bytes(sample)


def decode_packet(data: bytes) -> Sample:
    if len(data) != RX_PACKET_LENGTH:
        raise ValueError(f"Unexpected packet length. Got {len(data)} bytes, expected {RX_PACKET_LENGTH}.")
    if data[0] != RX_SYNC_BYTE_VALUE:
        raise ValueError(f"Wrong sync byte. Got {data[0]}, expected {RX_SYNC_BYTE_VALUE}.")

    return sample_from_bytes(bytes(data[1:]))
