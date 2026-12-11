LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;
USE work.range_pkg.ALL;

ENTITY oscilloscope IS
    PORT (
        -- Clock signal
        CLK100MHZ : IN STD_LOGIC;

        -- Reset signal
        CPU_RESETN : IN STD_LOGIC;

        -- UART
        UART_TX_OUT : OUT STD_LOGIC;
        UART_RX_IN : IN STD_LOGIC;

        -- XADC analog input, channel 3
        vauxp3 : IN STD_LOGIC;
        vauxn3 : IN STD_LOGIC;

        -- Attenuator SPI Signals
        ATTENUATOR_MCLK : OUT STD_LOGIC;
        ATTENUATOR_CS : OUT STD_LOGIC;
        ATTENUATOR_DATA : OUT STD_LOGIC;

        -- Gain Controller SPI Signals
        GAIN_CONTROLLER_MCLK : OUT STD_LOGIC;
        GAIN_CONTROLLER_CS : OUT STD_LOGIC;
        GAIN_CONTROLLER_DATA : OUT STD_LOGIC;
        
        -- Error signals to leds
        FRAMING_ERROR_LED : OUT STD_LOGIC;
        AGC_ERROR_LED : OUT STD_LOGIC;
        TRIGGER_MODE_LED : OUT STD_LOGIC;
        CLIPPING_LED : OUT STD_LOGIC;
        TRIGGER_ENABLED_LED : OUT STD_LOGIC;
        
        -- Trigger level. The 11 most significant bits of trigger level
        TRIGGER_LEVEL_LEDS : OUT STD_LOGIC_VECTOR(10 downto 0)
    );
END ENTITY oscilloscope;

ARCHITECTURE rtl OF oscilloscope IS
    CONSTANT RAM_DATA_WIDTH : INTEGER := 20;
    CONSTANT RAM_ADDRESS_WIDTH : INTEGER := 10;
    CONSTANT STREAMING_DECIMATION_FACTOR : INTEGER := 512;
    CONSTANT CLK_FREQ : POSITIVE := 100_000_000;
    CONSTANT BAUDRATE : POSITIVE := 115_200;
    CONSTANT TIMEOUT_CYCLES : INTEGER := 64;

    -- RAM signals
    SIGNAL write_enable : STD_LOGIC;
    SIGNAL data_in : STD_LOGIC_VECTOR(RAM_DATA_WIDTH - 1 DOWNTO 0);
    SIGNAL address_in : unsigned(RAM_ADDRESS_WIDTH - 1 DOWNTO 0);
    SIGNAL data_out : STD_LOGIC_VECTOR(RAM_DATA_WIDTH - 1 DOWNTO 0);
    SIGNAL address_out : unsigned(RAM_ADDRESS_WIDTH - 1 DOWNTO 0);

    -- Trigger detector to capture FSM and streaming decimator
    SIGNAL d_sample : STD_LOGIC_VECTOR(19 DOWNTO 0);
    SIGNAL d_sample_valid : STD_LOGIC;

    -- Capture FSM to dumping machine
    SIGNAL capture_done : STD_LOGIC;
    SIGNAL first_capture_address : unsigned(RAM_ADDRESS_WIDTH - 1 DOWNTO 0);
    SIGNAL dump_done : STD_LOGIC;

    -- Dumping machine to UART TX via mux
    SIGNAL dumping_data : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL dumping_data_valid : STD_LOGIC;

    -- Streaming decimator to streaming controller
    SIGNAL decimated_sample : STD_LOGIC_VECTOR(19 DOWNTO 0);
    SIGNAL decimated_sample_valid : STD_LOGIC;

    -- Streaming controller to UART TX via mux
    SIGNAL streaming_data : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL streaming_data_valid : STD_LOGIC;

    -- UART TX
    SIGNAL uart_tx_data : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL uart_tx_data_valid : STD_LOGIC;
    SIGNAL uart_tx_data_ready : STD_LOGIC;

    -- UART RX to config registers
    SIGNAL rx_byte : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL rx_byte_valid : STD_LOGIC;

    -- Config registers outputs
    SIGNAL trigger_mode : STD_LOGIC;
    SIGNAL trigger_level : STD_LOGIC_VECTOR(19 DOWNTO 0);
    SIGNAL trigger_enabled : STD_LOGIC;
    SIGNAL force_trigger : STD_LOGIC;
    SIGNAL force_reset_n : STD_LOGIC;
    SIGNAL restart : STD_LOGIC;

    -- Trigger detector to capture FSM
    SIGNAL trigger_detected : STD_LOGIC;

    -- ADC to AGC and level converter
    SIGNAL sample         : STD_LOGIC_VECTOR(11 DOWNTO 0);
    SIGNAL sample_valid   : STD_LOGIC;
    SIGNAL adc_timeout    : STD_LOGIC;

    -- AGC to level converter
    SIGNAL sample_val_out : STD_LOGIC;
    SIGNAL range_sel      : range_idx_t;

    -- AGC <-> SPI
    SIGNAL Selected_Gain  : STD_LOGIC_VECTOR(2 DOWNTO 0);
    SIGNAL Selected_Atten : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL Gain           : STD_LOGIC;
    SIGNAL atten          : STD_LOGIC;
    SIGNAL busy           : STD_LOGIC;

    -- Level converter to trigger detector
    SIGNAL c_sample       : STD_LOGIC_VECTOR(19 DOWNTO 0);
    SIGNAL c_sample_valid : STD_LOGIC;

    -- Intermediate reset signals. Can be set by CPURESETN and the config register
    SIGNAL reset : STD_LOGIC;
    SIGNAL reset_n : STD_LOGIC;

    -- Internal XADC signals
    SIGNAL XADC_EOC   : STD_LOGIC;
    SIGNAL XADC_DRDY  : STD_LOGIC;
    SIGNAL XADC_DO    : STD_LOGIC_VECTOR(15 DOWNTO 0);
    SIGNAL XADC_DEN   : STD_LOGIC;
    SIGNAL XADC_DADDR : STD_LOGIC_VECTOR(6 DOWNTO 0);
    SIGNAL XADC_DWE   : STD_LOGIC;

    COMPONENT xadc_wiz_0 IS
    PORT (
        daddr_in    : IN STD_LOGIC_VECTOR(6 DOWNTO 0);
        dclk_in     : IN STD_LOGIC;
        den_in      : IN STD_LOGIC;
        di_in       : IN STD_LOGIC_VECTOR(15 DOWNTO 0);
        dwe_in      : IN STD_LOGIC;
        reset_in    : IN STD_LOGIC;

        vp_in       : IN STD_LOGIC;
        vn_in       : IN STD_LOGIC;
        vauxp3      : IN STD_LOGIC;
        vauxn3      : IN STD_LOGIC;

        busy_out    : OUT STD_LOGIC;
        channel_out : OUT STD_LOGIC_VECTOR(4 DOWNTO 0);
        do_out      : OUT STD_LOGIC_VECTOR(15 DOWNTO 0);
        drdy_out    : OUT STD_LOGIC;
        eoc_out     : OUT STD_LOGIC;
        eos_out     : OUT STD_LOGIC;
        alarm_out   : OUT STD_LOGIC
    );
END COMPONENT;
BEGIN
    restart <= '0';
    reset <= NOT reset_n;
    reset_n <= CPU_RESETN and force_reset_n;

    -- Data MUX
    uart_tx_data <= dumping_data WHEN capture_done = '1' ELSE streaming_data;

    -- Valid MUX
    uart_tx_data_valid <= dumping_data_valid WHEN capture_done = '1' ELSE streaming_data_valid;
    
    TRIGGER_MODE_LED <= trigger_mode;
    TRIGGER_LEVEL_LEDS <= trigger_level(19 downto 8);
    TRIGGER_ENABLED_LED <= trigger_enabled;


    AGC_inst : ENTITY work.AGC
        PORT MAP(
            clk_100mhz     => CLK100MHZ,
            reset          => reset,
            sample         => sample,          -- raw XADC code
            sample_valid   => sample_valid,    -- from the XADC interface
            sample_val_out => sample_val_out,  -- gated, to the level converter
            range_sel      => range_sel,
            error          => AGC_ERROR_LED,
            Selected_Gain  => Selected_Gain,
            Selected_Atten => Selected_Atten,
            Gain           => Gain,
            atten          => atten,
            busy           => busy
        );

    SPI_inst : ENTITY work.SPI_PGA_ATT
        PORT MAP(
            clk            => CLK100MHZ,
            PGA_CLK        => GAIN_CONTROLLER_MCLK,   -- PGA = gain controller
            PGA_CS         => GAIN_CONTROLLER_CS,
            PGA_SI         => GAIN_CONTROLLER_DATA,
            POT_CLK        => ATTENUATOR_MCLK,        -- pot = attenuator
            POT_CS         => ATTENUATOR_CS,
            POT_SI         => ATTENUATOR_DATA,
            Selected_Gain  => Selected_Gain,
            Selected_Atten => Selected_Atten,
            Gain           => Gain,
            atten          => atten,
            busy           => busy
        );

    LC_inst : ENTITY work.Level_Converter
        PORT MAP(
            clk_100mhz       => CLK100MHZ,
            reset            => reset,
            sample           => sample,          -- raw ADC code, same as the AGC
            range_sel        => range_sel,       -- from the AGC
            sample_valid     => sample_val_out,  -- from the AGC, NOT the XADC
            Sample_out       => c_sample,        -- to the trigger detector
            Sample_out_valid => c_sample_valid,
            clip             => CLIPPING_LED
        );

    ram_inst : ENTITY work.ram
        GENERIC MAP(
            DATA_WIDTH => RAM_DATA_WIDTH,
            ADDRESS_WIDTH => RAM_ADDRESS_WIDTH
        )
        PORT MAP(
            clk => CLK100MHZ,
            write_enable => write_enable,
            data_in => data_in,
            address_in => address_in,
            data_out => data_out,
            address_out => address_out
        );

    dumping_machine_inst : ENTITY work.dumping_machine
        GENERIC MAP(
            ADDRESS_WIDTH => RAM_ADDRESS_WIDTH,
            START_BYTE => x"A5"
        )
        PORT MAP(
            clk => CLK100MHZ,
            reset_n => reset_n,
            capture_done => capture_done,
            first_capture_address => first_capture_address,
            dump_done => dump_done,
            address_out => address_out,
            data_out => data_out,
            dumping_data => dumping_data,
            dumping_data_valid => dumping_data_valid,
            uart_tx_data_ready => uart_tx_data_ready
        );

    streaming_decimator_inst : ENTITY work.streaming_decimator
        GENERIC MAP(
            DECIMATION_FACTOR => STREAMING_DECIMATION_FACTOR
        )
        PORT MAP(
            clk => CLK100MHZ,
            reset_n => reset_n,
            data_in => d_sample,
            data_in_valid => d_sample_valid,
            data_out => decimated_sample,
            data_out_valid => decimated_sample_valid
        );

    streaming_controller_inst : ENTITY work.streaming_controller
        GENERIC MAP(
            START_BYTE => x"A5"
        )
        PORT MAP(
            clk => CLK100MHZ,
            reset_n => reset_n,
            d_sample => decimated_sample,
            d_sample_valid => decimated_sample_valid,
            uart_tx_data_ready => uart_tx_data_ready,
            streaming_data_valid => streaming_data_valid,
            streaming_data => streaming_data
        );

    uart_tx_inst : ENTITY work.uart_tx
        GENERIC MAP(
            CLK_FREQ => CLK_FREQ,
            BAUDRATE => BAUDRATE
        )
        PORT MAP(
            data => uart_tx_data,
            valid => uart_tx_data_valid,
            clk => CLK100MHZ,
            reset_n => reset_n,
            tx => UART_TX_OUT,
            ready => uart_tx_data_ready
        );

    uart_rx_inst : ENTITY work.uart_rx
        GENERIC MAP(
            CLK_FREQ => CLK_FREQ,
            BAUDRATE => BAUDRATE
        )
        PORT MAP(
            clk => CLK100MHZ,
            reset_n => reset_n,
            rx => UART_RX_IN,
            rx_data => rx_byte,
            rx_data_valid => rx_byte_valid,
            framing_error => FRAMING_ERROR_LED
        );

    capture_fsm_inst : ENTITY work.capture_fsm
        GENERIC MAP(
            ADDR_BITS => RAM_ADDRESS_WIDTH
        )
        PORT MAP(
            clk_100mhz => CLK100MHZ,
            reset => reset,
            d_sample => d_sample,
            d_sample_valid => d_sample_valid,
            trigger_detected => trigger_detected,
            restart => restart,
            force_trigger => force_trigger,
            dump_done => dump_done,
            data_in => data_in,
            unsigned(address_in) => address_in,
            write_enable => write_enable,
            unsigned(first_capture_address) => first_capture_address,
            trigger_address => OPEN,
            end_capture_address => OPEN,
            capture_done => capture_done
        );

    config_registers_inst : ENTITY work.config_registers
        GENERIC MAP(
            START_BYTE => x"A5"
        )
        PORT MAP(
            clk => CLK100MHZ,
            reset_n => CPU_RESETN,
            rx_byte => rx_byte,
            rx_byte_valid => rx_byte_valid,
            trigger_mode => trigger_mode,
            trigger_level => trigger_level,
            force_trigger => force_trigger,
            force_reset_n => force_reset_n,
            trigger_enabled => trigger_enabled
        );

    xadc_inst : xadc_wiz_0
        PORT MAP (
            daddr_in    => XADC_DADDR,
            dclk_in     => CLK100MHZ,
            den_in      => XADC_DEN,
            di_in       => (OTHERS => '0'),
            dwe_in      => XADC_DWE,
            reset_in    => reset,

            vp_in       => '0',
            vn_in       => '0',
            vauxp3      => vauxp3,
            vauxn3      => vauxn3,

            busy_out    => OPEN,
            channel_out => OPEN,
            do_out      => XADC_DO,
            drdy_out    => XADC_DRDY,
            eoc_out     => XADC_EOC,
            eos_out     => OPEN,
            alarm_out   => OPEN
        );

    adc_interface_inst : ENTITY work.adc_interface
        GENERIC MAP(
            TIMEOUT_CYCLES => TIMEOUT_CYCLES
        )
        PORT MAP(
            clk_100mhz => CLK100MHZ,
            reset => reset,
            eoc => XADC_EOC,
            drdy => XADC_DRDY,
            do => XADC_DO,
            den => XADC_DEN,
            daddr => XADC_DADDR,
            dwe => XADC_DWE,
            sample => sample,
            sample_valid => sample_valid,
            reader_busy   => OPEN,
            error_timeout => adc_timeout
        );

    trigger_detector_inst : ENTITY work.trigger_detector
        port map (
            clk => CLK100MHZ,
            reset => reset,
            c_sample => signed(c_sample),
            c_sample_valid => c_sample_valid,
            trigger_level => signed(trigger_level),
            trigger_mode => trigger_mode,
            force_trigger => force_trigger,
            STD_LOGIC_VECTOR(d_sample) => d_sample,
            d_sample_valid => d_sample_valid,
            trigger_detected => trigger_detected,
            trigger_enabled => trigger_enabled
        );


END ARCHITECTURE rtl;