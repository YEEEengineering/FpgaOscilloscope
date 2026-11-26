from client.link import FakeLink, Link
from client.models import SimulationConfiguration


def main():
    testing = True
    link: Link

    if testing:
        config = SimulationConfiguration(simulated_frequency=1_000, simulated_sample_rate=1_000_000)
        link = FakeLink(config)
    else:
        raise NotImplementedError("UART mode is not set up yet")

    print("Starting the Oscilloscope viewer...")
    link.close()
