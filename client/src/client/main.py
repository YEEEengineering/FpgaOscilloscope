from client.link import FakeLink, UARTLink,Link
from client.models import SimulationConfiguration, ClientConfiguration 


def main():
    testing = True
    link: Link
    config : ClientConfiguration

    if testing:
        config = SimulationConfiguration()
        link = FakeLink(config)
    else:
        config = ClientConfiguration()
        link = UARTLink(config)

    

    print("Starting the Oscilloscope viewer...")
    link.close()
