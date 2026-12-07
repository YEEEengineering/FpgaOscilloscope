# Written by Martin with the help of claude
import numpy

class FloatRingBuffer():
    _data : numpy.ndarray
    _size : int
    _head : int
    _count : int

    def __init__(self, size: int):
        if size <= 0:
            raise ValueError(f"Ring buffer size must be positive, got {size}.")
        self._data = numpy.zeros(size, dtype=numpy.float64)
        self._size = size
        self._head = 0
        self._count = 0

    def store(self, values: list[float]) -> None:
        """Appends values, overwriting the oldest ones when full."""
        if len(values) == 0:
            return

        array = numpy.asarray(values, dtype=numpy.float64)
        # Only the newest _size values can survive
        if len(array) > self._size:
            array = array[-self._size:]

        n = len(array)
        end = self._head + n
        if end <= self._size:
            self._data[self._head:end] = array
        else:
            first = self._size - self._head
            self._data[self._head:] = array[:first]
            self._data[:n - first] = array[first:]

        self._head = end % self._size
        self._count = min(self._count + n, self._size)

    def get(self) -> numpy.ndarray:
        """Returns a copy of the stored values, oldest first."""
        if self._count < self._size:
            return self._data[:self._count].copy()
        return numpy.concatenate((self._data[self._head:], self._data[:self._head]))
