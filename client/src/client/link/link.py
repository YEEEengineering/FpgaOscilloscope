from abc import ABC, abstractmethod

class Link(ABC):
    @abstractmethod
    def write(self, data: bytes) -> None:
        """Send the specified bytes."""

    @abstractmethod
    def read(self, max_bytes: int) -> bytes:
        """Read the received bytes. Blocks until at least
        one byte is received."""

    @abstractmethod
    def close(self) -> None:
        """Closes the connection."""
