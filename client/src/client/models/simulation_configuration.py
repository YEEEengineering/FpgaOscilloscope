from .configuration import ClientConfiguration

class SimulationConfiguration(ClientConfiguration):
    simulated_frequency : int = 1000
    simulated_sample_rate : int = 1000000