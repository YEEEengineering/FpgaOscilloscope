# FPGA Oscilloscope

An oscilloscope built from a Nexsys A7 FPGA board, a Python client and a custom-designed PCB.

## FPGA

The FPGA is the central unit of the system and consists of multiple modules. It continuously records the samples captured by the XADC to memory, and also streams a decimated version of the signal, set by the configured decimation factor, over UART to the Python client, which displays the received signal in real time.

The FPGA also supports a configurable trigger level and trigger mode, both set over UART from the Python client. When a trigger is detected:

1. The FPGA keeps filling the memory with new samples until it holds the same number of samples before and after the trigger.
2. The saved samples are sent to the Python client, which displays them.

### Structure

The diagram below shows the FPGA modules and the signals connecting them. Thick arrows are multi-bit buses and thin arrows are single-bit signals.

<img src="pictures/structure_diagram.svg" alt="Wire diagram of the FPGA modules and the signals between them" width="100%">

- **Sampling:** The ADC interface reads 12-bit samples from the XADC. The level converter turns them into 20-bit fixed-point values that account for the current input range, and the trigger detector compares these to the trigger level.
- **Capture:** The capture FSM writes the samples to RAM. When a capture is complete, the dumping machine reads it from RAM and sends it to the client.
- **Streaming:** In parallel, the streaming decimator and streaming controller send a reduced number of samples to the client for the real-time view.
- **UART:** Streaming and dumping share one UART transmitter. Two multiplexers select the dumping machine when a capture is complete, and the streaming controller otherwise. In the other direction, bytes from the client are received by UART RX and stored in the config registers, which hold the trigger settings.

The automatic gain control (AGC) is not drawn as a separate module. It selects the input range based on the sample values, and sets the gain and attenuation on the PCB through the SPI interface.

The top-level module connecting everything is [`oscilloscope.vhdl`](fpga/src/assemblies/oscilloscope.vhdl).

## Python Client

The Python client uses [uv](https://docs.astral.sh/uv/) for package management and [pyqtgraph](https://www.pyqtgraph.org/) for the UI. The client supports:

- Viewing the captured waveform in real time
- Displaying a received capture (caused by a trigger)
- Setting the trigger level and trigger mode
- Different display options for automatically resizing the plot

### Running the client

To run the client, uv has to be installed. This can be done via pip:

```bash
pip install uv
```

Then navigate to the `client` folder and start the client:

```bash
cd client
uv run client
```

The baud rate, port and other settings are specified in [`configuration.py`](client/src/client/models/configuration.py).

When the client is running, you should see a plot like this:

<img src="pictures/ui.png" alt="The oscilloscope client displaying a sine wave, with trigger and display settings to the right" width="700">

### Running without hardware

To test the client without an FPGA, use the `--fake` flag, which replaces the UART link with a simulated one that generates a sine wave:

```bash
uv run client --fake
```

The simulated link ignores the trigger level and trigger mode, but a capture can be simulated with the **Force trigger** button. Please try it out for yourself :)

## PCB

The PCB has been designed and manufactured, but is not yet part of this repo.
