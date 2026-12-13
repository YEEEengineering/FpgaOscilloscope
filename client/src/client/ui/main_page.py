from client.scope import Scope
from client.protocol import TriggerMode
from client.models import ClientConfiguration
from client.utils import float_range, samples_to_seconds, streaming_rate, time_axis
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
        self._time = numpy.array([])
        self._data = numpy.array([])

        # Setting the plot
        self.plot = pg.PlotWidget()
        self.plot.showGrid(x=True, y=True)
        self.plot.setLabel("bottom", "Time", units="s")
        self.plot.setLabel("left", "Voltage", units="V")
        self.curve = self.plot.plot(pen='y')

        y_min, y_max = float_range()
        self._y_min, self._y_max = y_min, y_max
        self.plot.setYRange(y_min, y_max, padding=0)
        self.plot.setLimits(yMin=y_min, yMax=y_max)

        # Trigger widgets
        self.trigger_enabled_box = QtWidgets.QCheckBox("Enable trigger")
        self.rising_trigger_radio_button = QtWidgets.QRadioButton("Rising trigger")
        self.falling_trigger_radio_button = QtWidgets.QRadioButton("Falling trigger")
        self.trigger_mode_group = QtWidgets.QButtonGroup()
        self.trigger_mode_group.addButton(self.rising_trigger_radio_button)
        self.trigger_mode_group.addButton(self.falling_trigger_radio_button)
        self.trigger_level_input = QtWidgets.QDoubleSpinBox()
<<<<<<< HEAD
        self.trigger_level_input.setDecimals(3)
        self.trigger_level_input.setSingleStep(0.1)
        self.trigger_level_input.setRange(y_min, y_max - 0.001)
        self.trigger_level_input.setSuffix(" V")

        # Display setting widgets
        self.automatic_resize_y_check = QtWidgets.QCheckBox("Automatic resize Y")
        self.lock_x_check = QtWidgets.QCheckBox("Lock X")
        self.lock_x_value = QtWidgets.QDoubleSpinBox()
        window_rate = streaming_rate(self._config.sample_rate, self._config.decimation_factor)
        window_seconds = samples_to_seconds(self._config.window_size, window_rate)
        self.lock_x_value.setDecimals(5)
        self.lock_x_value.setSuffix(" s")
        self.lock_x_value.setRange(0.00001, window_seconds)
        self.lock_x_value.setValue(window_seconds)
        self.lock_x_value.setEnabled(False)

=======

        # TODO: Add correct range here and double check the trigger level calc
        self.trigger_level_input.setRange(-8, 8)

        # Display setting widgets
        self.automatic_resize_y_check = QtWidgets.QCheckBox("Automatic resize Y")
        self.automatic_resize_x_check = QtWidgets.QCheckBox("Automatic resize X")
        self.manual_x_mode_value = QtWidgets.QDoubleSpinBox()
        self.manual_x_mode_value.setRange(0.0000001, (self._config.sample_rate / self._config.decimation_factor) / self._config.batch_size)

>>>>>>> 3fd3b87148e9a78ee3af60e5a1863607732d3ff7
        # Action button widgets
        self.force_reset_button = QtWidgets.QPushButton("Force reset")
        self.force_trigger_button = QtWidgets.QPushButton("Force trigger")
        self.release_trigger_button = QtWidgets.QPushButton("Release trigger")
        self.release_trigger_button.setEnabled(False)

<<<<<<< HEAD
=======

>>>>>>> 3fd3b87148e9a78ee3af60e5a1863607732d3ff7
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
<<<<<<< HEAD
        display_settings_layout.addWidget(self.lock_x_check)
        display_settings_layout.addWidget(self.lock_x_value)
=======
        display_settings_layout.addWidget(self.automatic_resize_x_check)
        display_settings_layout.addWidget(self.manual_x_mode_value)
>>>>>>> 3fd3b87148e9a78ee3af60e5a1863607732d3ff7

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
        self.automatic_resize_y_check.toggled.connect(self._update_resize_y)
        self.lock_x_check.toggled.connect(self._update_lock_x)
        self.lock_x_value.valueChanged.connect(self._update_view)

        # Update timer
        self.timer = QtCore.QTimer()
        self.timer.timeout.connect(self._update)
        self.timer.start(30)
    
    def _reset(self):
        logger.info("Force reset pressed")
        self._scope.reset()
        self._set_capture_displayed(False)

    def _release_trigger(self):
        self._set_capture_displayed(False)
        self._scope.release_trigger()

    def _set_capture_displayed(self, displayed: bool):
        self._capture_displayed = displayed
        self.release_trigger_button.setEnabled(displayed)
        self.lock_x_check.setEnabled(not displayed)
        self.lock_x_value.setEnabled(not displayed and self.lock_x_check.isChecked())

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
            data = numpy.array([sample.get_float() for sample in self._scope.capture])
            rate = self._config.sample_rate
            self._set_capture_displayed(True)
        # No capture, just update the streaming
        else:
            data = self._scope.get_window()
            rate = streaming_rate(self._config.sample_rate, self._config.decimation_factor)

        self._data = data
        self._time = time_axis(len(data), rate)

        # Shifting the capture if not displaying capture
        if not self._capture_displayed and len(data) > 0:
            self._time -= self._time[-1]
        self.curve.setData(self._time, self._data)
        self._update_view()

    def _update_resize_y(self, enabled: bool):
        if not enabled:
            self.plot.setYRange(self._y_min, self._y_max, padding=0)
        self._update_view()

    def _update_lock_x(self, enabled: bool):
        self.lock_x_value.setEnabled(enabled)
        self._update_view()

    def _update_view(self):
        if len(self._time) == 0:
            return
        x_min = self._time[0]
        x_max = self._time[-1]
        if self.lock_x_check.isChecked() and not self._capture_displayed:
            width = self.lock_x_value.value()
            x_min = x_max - width

        self.plot.setXRange(x_min, x_max, padding=0)

        if self.automatic_resize_y_check.isChecked():
            visible = self._data[(self._time >= x_min) & (self._time <= x_max)]
            limit = 1.1 * numpy.abs(visible).max(initial=0)
            if limit > 0:
                self.plot.setYRange(-limit, limit, padding=0)
