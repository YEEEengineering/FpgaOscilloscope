# Written by Martin
from client.protocol import PacketReader, TriggerMode, create_force_trigger_packet, create_reset_packet, create_trigger_value_packet, create_trigger_mode_packet
from client.link import Link
from client.models import ClientConfiguration, Sample
from .ring_buffer import FloatRingBuffer
from threading import Thread, Lock, Event
import numpy

class Scope():
    _link : Link
    _reader_thread : Thread
    _packet_reader : PacketReader
    _config : ClientConfiguration

    # Holds the current streaming samples. Is owned by the reader thread
    _window : FloatRingBuffer 
    _window_lock : Lock

    # Holds the capture. Also owned by the reading thread until capture is done. When set, the ui owns it.
    capture : list[int]
    capture_done_event : Event

    # State of the oscilloscope. True if we are currently receiving a capture
    _currently_capturing : bool

    # Event to stop the reading thread. Used when resetting
    _stop_reading_thread_event : Event

    def __init__(self, link: Link, config: ClientConfiguration):
        self._link = link
        self._packet_reader = PacketReader()
        self._config = config
        self._window = FloatRingBuffer(config.window_size)
        self._window_lock = Lock()
        self.capture = list[float]()
        self.capture_done_event = Event()
        self._currently_capturing = False
        self._stop_reading_thread_event = Event()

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
    def set_trigger_value(self, value: int):
        packet = create_trigger_value_packet(value)
        self._link.write(packet)

    """Force reset on the fpga and the oscilloscope"""
    def reset(self):
        # Stop the reading thread
        self._stop_reading_thread.set()
        self._reader_thread.join()
        self._stop_reading_thread.clear()

        # Create and send reset packet
        packet = create_reset_packet()
        self._link.write(packet)

        # Reset all fields
        self.__init__()

        # Start the reading thread again
        self.start()



    """Force a trigger for the fpga"""
    def force_trigger(self):
        packet = create_force_trigger_packet()
        self._link.write(packet)

    """Internal main function for the running thread. If the stop signal is set, the reading thread returns."""
    def _run(self):
        while True and not self._stop_reading_thread_event.is_set():
            data = self._link.read(self._config.batch_size)
            samples = self._packet_reader.parsePackets(data)

            # If we receive capture samples
            if self._currently_capturing or any(sample.is_capture for sample in samples):
                self._currently_capturing = True
                self.capture.append(samples)
                # If a complete capture is done set the flag and return
                if self.capture == self._config.capture_size:
                    self.capture_done_event.set()
                    break

            else:
                with self._window_lock:
                    self._window.store([sample.get_float() for sample in samples])

        