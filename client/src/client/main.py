from client.link import FakeLink, UARTLink,Link
from client.models import SimulationConfiguration, ClientConfiguration 
from client.scope import Scope
from client.ui import MainPage

import argparse
import logging
import pyqtgraph as pg
import sys

def main():
    parser = argparse.ArgumentParser(description="Oscilloscope client")
    parser.add_argument("--fake", action="store_true", help="use the simulated link instead of the FPGA")
    args = parser.parse_args()

    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(name)s: %(message)s")

    link: Link
    config : ClientConfiguration
    scope : Scope

    if args.fake:
        config = SimulationConfiguration()
        link = FakeLink(config)
    else:
        config = ClientConfiguration()
        link = UARTLink(config.port, config.baudrate, config.timeout)

    print("Starting the Oscilloscope viewer...")

    scope = Scope(link, config)
    scope.start()

    app = pg.mkQApp("Oscilloscope")
    window = MainPage(scope, config)
    window.show()
    sys.exit(app.exec()) 

