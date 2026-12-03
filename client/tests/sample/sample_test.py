from client.models import Sample

def test_byte_conversion():
    sample_bytes = bytes([0x01, 0x00, 0xFF, 0xFF])
    sample = Sample.from_bytes(sample_bytes)
    retreived_bytes = sample.to_bytes()
    assert sample_bytes == retreived_bytes

