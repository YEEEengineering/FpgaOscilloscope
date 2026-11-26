from pydantic import BaseModel, Field

class ClientConfiguration(BaseModel):
    baudrate : int = 115200
    bufferSize : int = 2**8

    
