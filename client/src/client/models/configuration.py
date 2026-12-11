from pydantic import BaseModel

class ClientConfiguration(BaseModel):
    # UART settings
    port : str = "/dev/tty.usbserial-0001"
    baudrate : int = 115200
    timeout : float = 0.1

    # Window configuration for the scope. How many samples to display
    window_size : int = 25_000

    # How many samples to read for each loop in the Scope
    batch_size : int = 1000

    # How large a capture is
    capture_size : int = 2**15

    # Rate the capture samples are taken at (samples per second)
    sample_rate : int = 1_000_000_000

    # Decimation factor set on the fpga
    decimation_factor : int = 512
