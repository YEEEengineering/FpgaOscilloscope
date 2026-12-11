import pyqtgraph as pg

from client.link import FakeLink
from client.models import SimulationConfiguration, TriggerMode
from client.scope import Scope
from client.ui import MainPage

"""Simple test which instansiates the scope with fake link
    and test the scopes public functions."""
def test_ui_and_scope():
    config = SimulationConfiguration()
    link = FakeLink(config)
    scope = Scope(link, config)
    scope.start()

    app = pg.mkQApp("Oscilloscope test")
    window = MainPage(scope, config)

    scope.set_trigger_mode(TriggerMode.rising)
    scope.set_trigger_mode(TriggerMode.falling)
    scope.set_trigger_value(1)
    scope.set_trigger_enabled(False)
    scope.force_trigger()
    window._update()
    scope.release_trigger()
    scope.reset()
    scope.get_window()
