from client.models import CaptureSample, StreamingSample
from client.protocol import PacketReader, create_capture_packet, create_streaming_packet

"""Tests for PacketReader: framing, resyncing and packets split across reads."""

STREAMING = StreamingSample(value=-5)
CAPTURE = CaptureSample(value=7, address=3)
STREAMING_PACKET = create_streaming_packet(STREAMING)
CAPTURE_PACKET = create_capture_packet(CAPTURE)


def test_single_packet():
    result = PacketReader().parsePackets(STREAMING_PACKET)
    assert result.streaming_samples == [STREAMING]
    assert result.capture_samples == []


def test_mixed_packets_are_sorted():
    result = PacketReader().parsePackets(STREAMING_PACKET + CAPTURE_PACKET + STREAMING_PACKET)
    assert result.streaming_samples == [STREAMING, STREAMING]
    assert result.capture_samples == [CAPTURE]


def test_empty_input():
    result = PacketReader().parsePackets(b"")
    assert result.streaming_samples == []
    assert result.capture_samples == []


def test_packet_split_across_reads():
    reader = PacketReader()
    data = STREAMING_PACKET + CAPTURE_PACKET

    first = reader.parsePackets(data[:5])
    assert first.streaming_samples == [] and first.capture_samples == []

    second = reader.parsePackets(data[5:11])
    assert second.streaming_samples == [STREAMING]
    assert second.capture_samples == []

    third = reader.parsePackets(data[11:])
    assert third.streaming_samples == []
    assert third.capture_samples == [CAPTURE]


def test_byte_by_byte():
    reader = PacketReader()
    streaming, capture = [], []
    for byte in STREAMING_PACKET + CAPTURE_PACKET:
        result = reader.parsePackets(bytes([byte]))
        streaming += result.streaming_samples
        capture += result.capture_samples
    assert streaming == [STREAMING]
    assert capture == [CAPTURE]


def test_garbage_before_sync_is_skipped():
    result = PacketReader().parsePackets(b"\x01\x02\x03" + CAPTURE_PACKET)
    assert result.capture_samples == [CAPTURE]


def test_garbage_without_sync_is_discarded():
    reader = PacketReader()
    result = reader.parsePackets(b"\x01" * 20)
    assert result.streaming_samples == [] and result.capture_samples == []
    assert reader.parsePackets(STREAMING_PACKET).streaming_samples == [STREAMING]


def test_false_sync_byte_resyncs():
    reader = PacketReader()
    # 0xA5 followed by an invalid message type (0x09)
    result = reader.parsePackets(bytes([0xA5, 0x09]) + STREAMING_PACKET + CAPTURE_PACKET)
    assert result.streaming_samples == [STREAMING]
    assert result.capture_samples == [CAPTURE]

    # Reader must keep working on the next call
    assert reader.parsePackets(STREAMING_PACKET).streaming_samples == [STREAMING]
