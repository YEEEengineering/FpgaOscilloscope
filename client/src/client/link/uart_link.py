# Written by Martin
import serial
import threading
from client.link.link import Link

class UartLink(Link):
    _serializer : serial.Serial
    _lock : threading.Lock

    def __init__(self, port: str, baudrate: int, timeout: float):
        self._serializer = serial.Serial(port=port, baudrate=baudrate, timeout=timeout)
        self._lock = threading.Lock()

    def read(self, max_bytes : int) -> bytes:
        n = self._serializer.in_waiting
        return self._serializer.read(min(max(n, 1), max_bytes))


    def write(self, data : bytes) -> None:
        # Locking to enable multiple threads for calling the write method at the same time
        with self._lock:
            self._serializer.write(data)
    
    def close(self):
        self._serializer.cancel_write()
        self._serializer.cancel_read()
        self._serializer.close()