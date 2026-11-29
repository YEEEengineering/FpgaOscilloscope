from client.link import FakeLink, UARTLink,Link
from client.models import SimulationConfiguration, ClientConfiguration 
from client.protocol import PacketReader

def main():
    testing = True
    link: Link
    config : ClientConfiguration
    reader : PacketReader = PacketReader()

    if testing:
        config = SimulationConfiguration()
        link = FakeLink(config)
    else:
        config = ClientConfiguration()
        link = UARTLink(config)


    print("Starting the Oscilloscope viewer...")

    # Start ui viewer
    buffer = ring_buffer

    while True:
        data = link.read(4000)
        packets = reader.parsePackets(data)

        # If we are starting to receive a capture
        if len(packets.capture_samples) > 0:
            pass
        else:
            buffer.append(packets.streaming_samples)
