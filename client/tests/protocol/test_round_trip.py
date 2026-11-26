# Written by Martin
from client.protocol import rx_protocol, tx_protocol

"""Simple round trip test which tests if the a packet gets encoded and decoded is the same as the original."""

def test_tx_round_trip():
    packet = tx_protocol.create_configuration_packet(tx_protocol.ConfigurationKeys.trigger_value, -500)
    assert tx_protocol.decode_configuration_packet(packet) == (tx_protocol.ConfigurationKeys.trigger_value, -500)


def test_rx_round_trip():
    packet = rx_protocol.create_capture_packet(-500, 1234)
    assert rx_protocol.decode_configuration_packet(packet) == (rx_protocol.MessageType.capture, -500, 1234)
