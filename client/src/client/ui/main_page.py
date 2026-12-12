from client.scope import Scope
from client.protocol import TriggerMode
from client.models import ClientConfiguration
from client.models.sample import SAMPLE_MIN, SAMPLE_MAX, FRACTION_BITS
import pyqtgraph as pg
from pyqtgraph.Qt import QtCore, QtWidgets
import logging
import numpy

logger = logging.getLogger(__name__)

class MainPage(QtWidgets.QWidget):
    def __init__(self, scope: Scope, config: ClientConfiguration):
        super().__init__()
        self._scope = scope
        self._config = config
        self.setWindowTitle("Oscilloscope")
        self._capture_displayed = False

        # Setting the plot
        self.plot = pg.PlotWidget()
        self.plot.showGrid(x=True, y=True)
        self.plot.setLabel("bottom", "Time", units="s")
        self.plot.setLabel("left", "Voltage", units="V")
        self.curve = self.plot.plot(pen='y')

        # Fixed y range covering all values a sample can hold. X follows the data.
        y_min = SAMPLE_MIN / (1 << FRACTION_BITS)
        y_max = SAMPLE_MAX / (1 << FRACTION_BITS)
        self.plot.setYRange(y_min, y_max, padding=0)
        self.plot.setLimits(yMin=y_min, yMax=y_max)
        self.plot.enableAutoRange(x=True, y=False)

        # Trigger widgets
        self.trigger_enabled_box = QtWidgets.QCheckBox("Enable trigger")
        self.rising_trigger_radio_button = QtWidgets.QRadioButton("Rising trigger")
        self.falling_trigger_radio_button = QtWidgets.QRadioButton("Falling trigger")
        self.trigger_mode_group = QtWidgets.QButtonGroup()
        self.trigger_mode_group.addButton(self.rising_trigger_radio_button)
        self.trigger_mode_group.addButton(self.falling_trigger_radio_button)
        self.trigger_level_input = QtWidgets.QDoubleSpinBox()

        # TODO: Add correct range here and double check the trigger level calc
        self.trigger_level_input.setRange(-8, 8)

        # Display setting widgets
        self.automatic_resize_y_check = QtWidgets.QCheckBox("Automatic resize Y")
        self.automatic_resize_x_check = QtWidgets.QCheckBox("Automatic resize X")
        self.manual_x_mode_value = QtWidgets.QDoubleSpinBox()
        self.manual_x_mode_value.setRange(0.0000001, (self._config.sample_rate / self._config.decimation_factor) / self._config.batch_size)

        # Action button widgets
        self.force_reset_button = QtWidgets.QPushButton("Force reset")
        self.force_trigger_button = QtWidgets.QPushButton("Force trigger")
        self.release_trigger_button = QtWidgets.QPushButton("Release trigger")
        self.release_trigger_button.setEnabled(False)


        # Layout for the control panel
        control_widget = QtWidgets.QWidget()
        self.control_panel = QtWidgets.QVBoxLayout(control_widget)

        # Widget for trigger settings
        trigger_box_widget = QtWidgets.QGroupBox("Trigger")
        trigger_layout = QtWidgets.QVBoxLayout(trigger_box_widget)
        trigger_layout.addWidget(self.rising_trigger_radio_button)
        trigger_layout.addWidget(self.falling_trigger_radio_button)
        trigger_layout.addWidget(QtWidgets.QLabel("Trigger level:"))
        trigger_layout.addWidget(self.trigger_level_input)
        trigger_layout.addWidget(self.trigger_enabled_box)

        # Widget for display settings
        display_settings_widget = QtWidgets.QGroupBox("Display")
        display_settings_layout = QtWidgets.QVBoxLayout(display_settings_widget)
        display_settings_layout.addWidget(self.automatic_resize_y_check)
        display_settings_layout.addWidget(self.automatic_resize_x_check)
        display_settings_layout.addWidget(self.manual_x_mode_value)

        self.control_panel.addWidget(trigger_box_widget)
        self.control_panel.addWidget(display_settings_widget)
        self.control_panel.addStretch()
        self.control_panel.addWidget(self.force_reset_button)
        self.control_panel.addWidget(self.force_trigger_button)
        self.control_panel.addWidget(self.release_trigger_button)

        self.main_layout = QtWidgets.QHBoxLayout(self)
        self.main_layout.addWidget(self.plot, stretch=1)
        self.main_layout.addWidget(control_widget)

        # Callbacks
        self.force_reset_button.clicked.connect(self._reset)
        self.force_trigger_button.clicked.connect(self._force_trigger)
        self.rising_trigger_radio_button.toggled.connect(self._update_trigger_mode)
        self.trigger_level_input.editingFinished.connect(self._update_trigger_value)
        self.release_trigger_button.clicked.connect(self._release_trigger)
        self.trigger_enabled_box.checkStateChanged.connect(self._update_trigger_enabled)

        # Update timer
        self.timer = QtCore.QTimer()
        self.timer.timeout.connect(self._update)
        self.timer.start(30)
    
    def _reset(self):
        logger.info("Force reset pressed")
        self._scope.reset()
        self._capture_displayed = False
        self.release_trigger_button.setEnabled(False)

    def _release_trigger(self):
        self.release_trigger_button.setEnabled(False)
        self._capture_displayed = False
        self._scope.release_trigger()

    def _force_trigger(self):
        logger.info("Force trigger pressed")
        self._scope.force_trigger()

    def _update_trigger_value(self):
        logger.info(f"Trigger level set to {self.trigger_level_input.value()}")
        self._scope.set_trigger_value(self.trigger_level_input.value())

    def _update_trigger_mode(self):
        mode = TriggerMode.rising if self.rising_trigger_radio_button.isChecked() else TriggerMode.falling
        logger.info(f"Trigger mode set to {mode.name}")
        self._scope.set_trigger_mode(mode)

    def _update_trigger_enabled(self):
        enabled = self.trigger_enabled_box.isChecked()
        logger.info(f"Trigger enabled set to {enabled}")
        self._scope.set_trigger_enabled(enabled)
    
    def _update(self):
        # If we are done receiving a capture
        if self._scope.capture_done_event.is_set():
            if self._capture_displayed:
                return
            logger.info("Capture received")
            self.release_trigger_button.setEnabled(True)
            data = numpy.array([sample.get_float() for sample in self._scope.capture])
            rate = self._config.sample_rate
            self._capture_displayed = True
        # No capture, just update the streaming
        else:
            data = self._scope.get_window()
            rate = self._config.sample_rate / self._config.decimation_factor

        time = numpy.arange(len(data)) / rate
        self.curve.setData(time, data)
