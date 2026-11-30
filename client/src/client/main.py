from client.link import FakeLink, UARTLink,Link
from client.models import SimulationConfiguration, ClientConfiguration 
from client.scope import Scope
from client.ui import MainPage

import argparse


def main():
    parser = argparse.ArgumentParser(description="Oscilloscope client")
    parser.add_argument("--fake", action="store_true", help="use the simulated link instead of the FPGA")
    args = parser.parse_args()

    link: Link
    config : ClientConfiguration
    scope : Scope

    if args.fake:
        config = SimulationConfiguration()
        link = FakeLink(config)
    else:
        config = ClientConfiguration()
        link = UARTLink(config)

    print("Starting the Oscilloscope viewer...")

    scope = Scope(link, config)
    scope.start()

    main_page = MainPage(scope)
    main_page.run()
