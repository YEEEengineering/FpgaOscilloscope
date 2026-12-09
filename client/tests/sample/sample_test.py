from client.protocol import sample_from_bytes, sample_to_bytes

def test_byte_conversion():
    sample_bytes = bytes([0x01, 0x00, 0xFF, 0xFF])
    sample = sample_from_bytes(sample_bytes)
    retreived_bytes = sample_to_bytes(sample)
    assert sample_bytes == retreived_bytes

