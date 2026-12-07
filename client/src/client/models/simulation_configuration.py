from .configuration import ClientConfiguration

class SimulationConfiguration(ClientConfiguration):
    simulated_frequency : int = 2
    simulated_amplitude : int = 4
    simulated_packet_rate : int = 8000
    simulated_sample_rate : int = 100000