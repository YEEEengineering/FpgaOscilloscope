from pydantic import BaseModel, Field

class ClientConfiguration(BaseModel):
    # UART settings
    baudrate : int = 115200
    bufferSize : int = 2**8

    # Window configuration for the scope. How many samples to display...
    window_size : int = 2000

    # How many samples to read for each loop in the Scope
    batch_size : int = 1000

    # How large a capture is
    capture_size : int = 1000

    
