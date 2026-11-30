from client.scope import Scope
import pyqtgraph as pg
from pyqtgraph.Qt import QtCore, QtWidgets

class MainPage(QtWidgets.QWidget):
    def __init__(self, scope: Scope):
        super().__init__()
        self.setWindowTitle("Oscilloscope")

        # Setting the plot
        self.plot = pg.PlotWidget()
        self.plot.showGrid(x=True, y=True)

        # Buttons
        self.force_reset_button = QtWidgets.QPushButton("Force reset")
        self.force_trigger_button = QtWidgets.QPushButton("Force trigger")

        # Radio buttons for triggers
        self.rising_trigger_radio_button = QtWidgets.QRadioButton("Rising trigger")
        self.falling_trigger_radio_button = QtWidgets.QRadioButton("Falling trigger")
        self.trigger_mode_group = QtWidgets.QButtonGroup()
        self.trigger_mode_group.addButton(self.rising_trigger_radio_button)
        self.trigger_mode_group.addButton(self.falling_trigger_radio_button)

        # Input field for trigger value
        self.trigger_level_input = QtWidgets.QDoubleSpinBox()
        self.trigger_level_input.setRange(-32.0, 32)
        self.trigger_level_input.setDecimals(4)

        # Layout
        self.control_panel = QtWidgets.QHBoxLayout()
        self.control_panel.addWidget(self.force_reset_button)
        self.control_panel.addWidget(self.force_trigger_button)
        self.control_panel.addSpacing(20)
        self.control_panel.addWidget(self.rising_trigger_radio_button)
        self.control_panel.addWidget(self.falling_trigger_radio_button)
        self.control_panel.addSpacing(20)
        self.control_panel.addWidget(QtWidgets.QLabel("Trigger level:"))
        self.control_panel.addWidget(self.trigger_level_input)
        self.control_panel.addStretch()

        self.main_layout = QtWidgets.QVBoxLayout(self)
        self.main_layout.addWidget(self.plot, stretch=1)
        self.main_layout.addLayout(self.control_panel)

    def _update(self):
        # Add range later
        self.plot.setYRange() 