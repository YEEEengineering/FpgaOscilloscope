# Written by Martin
from client.protocol import PacketReader, TriggerMode, create_force_trigger_packet, create_reset_packet, create_trigger_value_packet, create_trigger_mode_packet, create_trigger_enabled_packet
from client.link import Link
from client.models import ClientConfiguration, Sample
from client.utils import float_to_fixed
from .ring_buffer import FloatRingBuffer
from threading import Thread, Lock, Event
import logging
import numpy

logger = logging.getLogger(__name__)

class Scope():
    _link : Link
    _reader_thread : Thread
    _packet_reader : PacketReader
    _config : ClientConfiguration

    # Holds the current streaming samples. Is owned by the reader thread
    _window : FloatRingBuffer 
    _window_lock : Lock

    # Holds the capture. Also owned by the reading thread until capture is done. When set, the ui owns it.
    capture : list[Sample]
    capture_done_event : Event

    # Event to stop the reading thread. Used when resetting
    _stop_reading_thread_event : Event

    def __init__(self, link: Link, config: ClientConfiguration):
        self._link = link
        self._config = config
        self._window_lock = Lock()
        self.capture_done_event = Event()
        self._stop_reading_thread_event = Event()
        self._reset_state()
        logger.info("Scope initialized")

    """Resets the sample and capture state. Only call while the reader thread is stopped."""
    def _reset_state(self) -> None:
        self._packet_reader = PacketReader()
        with self._window_lock:
            self._window = FloatRingBuffer(self._config.window_size)
        self.capture = list[Sample]()
        self.capture_done_event.clear()

    """Starting the oscilloscope reader thread."""
    def start(self) -> None:
        self._reader_thread = Thread(target=self._run, name="scope-reader", daemon=True)
        self._reader_thread.start()
        return

    def get_window(self) -> numpy.ndarray:
        """Copy of the latest streamed samples, oldest first. Safe to call from the UI."""
        with self._window_lock:
            return self._window.get()

    """Used by the ui to change trigger mode"""
    def set_trigger_mode(self, mode: TriggerMode):
        packet = create_trigger_mode_packet(mode)
        self._link.write(packet);

    """Used by the ui to set the trigger value"""
    def set_trigger_value(self, value: float):
        packet = create_trigger_value_packet(float_to_fixed(value))
        self._link.write(packet)

    def set_trigger_enabled(self, value: bool):
        packet = create_trigger_enabled_packet(value)
        self._link.write(packet)

    """Force reset on the fpga and the oscilloscope"""
    def reset(self):
        # Stop the reading thread
        self._stop_reading_thread_event.set()
        self._reader_thread.join()
        self._stop_reading_thread_event.clear()

        # Create and send reset packet
        packet = create_reset_packet()
        self._link.write(packet)

        # Reset all fields
        self._reset_state()

        # Start the reading thread again
        self.start()

    """Force a trigger for the fpga"""
    def force_trigger(self):
        packet = create_force_trigger_packet()
        self._link.write(packet)

    """Release a trigger. Called from the ui"""
    def release_trigger(self):
        self.capture = list[Sample]()
        self.capture_done_event.clear()

    """Internal main function for the running thread. If the stop signal is set, the reading thread returns."""
    def _run(self):
        while True and not self._stop_reading_thread_event.is_set():
            data = self._link.read(self._config.batch_size)
            samples = self._packet_reader.parsePackets(data)
            capture_samples = [sample for sample in samples if sample.is_capture]
            streaming_samples = [sample for sample in samples if not sample.is_capture]

            # Store capture samples
            with self._window_lock:
                self._window.store([sample.get_float() for sample in streaming_samples])

            # The the ui still does not display samples
            if not self.capture_done_event.is_set():
                logger.info(f"Capture filled: {len(self.capture)}/{self._config.capture_size}")
                self.capture.extend(capture_samples)
                if len(self.capture) >= self._config.capture_size:
                    logger.info("Capture done. Signal set...")
                    self.capture_done_event.set()
