library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity streaming_test_root is
    port (
        CLK100MHZ : in STD_LOGIC;
        CPU_RESETN : in STD_LOGIC;
        UART_TX : out STD_LOGIC;

        -- XADC analog inputs (VAUX3 = JXADC XA1, VP/VN = dedicated pins)
        vauxp3 : in STD_LOGIC;
        vauxn3 : in STD_LOGIC;
        vp_in : in STD_LOGIC;
        vn_in : in STD_LOGIC
    );
end streaming_test_root;

architecture Behavioral of streaming_test_root is
    signal reset : STD_LOGIC;

    signal data : STD_LOGIC_VECTOR(7 downto 0);
    signal valid : STD_LOGIC;
    signal ready : STD_LOGIC;

    signal xadc_eoc : STD_LOGIC;
    signal xadc_drdy : STD_LOGIC;
    signal xadc_do : STD_LOGIC_VECTOR(15 downto 0);
    signal xadc_den : STD_LOGIC;
    signal xadc_daddr : STD_LOGIC_VECTOR(6 downto 0);
    signal xadc_dwe : STD_LOGIC;

    signal adc_sample : STD_LOGIC_VECTOR(11 downto 0);
    signal adc_sample_valid : STD_LOGIC;
    signal adc_reader_busy : STD_LOGIC;
    signal adc_error_timeout : STD_LOGIC;

    signal d_sample : STD_LOGIC_VECTOR(19 downto 0);

begin
    reset <= not CPU_RESETN;

    d_sample <= x"00" & adc_sample;

    xadc_inst : entity work.xadc_wiz_0
    port map (
        dclk_in => CLK100MHZ,
        reset_in => reset,
        di_in => (others => '0'),
        daddr_in => xadc_daddr,
        den_in => xadc_den,
        dwe_in => xadc_dwe,
        drdy_out => xadc_drdy,
        do_out => xadc_do,
        vp_in => vp_in,
        vn_in => vn_in,
        vauxp3 => vauxp3,
        vauxn3 => vauxn3,
        channel_out => open,
        eoc_out => xadc_eoc,
        eos_out => open,
        alarm_out => open,
        busy_out => open
    );

    adc_interface_inst : entity work.adc_interface
    generic map (
        TIMEOUT_CYCLES => 64
    )
    port map (
        clk_100mhz => CLK100MHZ,
        reset => reset,
        eoc => xadc_eoc,
        drdy => xadc_drdy,
        do => xadc_do,
        den => xadc_den,
        daddr => xadc_daddr,
        dwe => xadc_dwe,
        sample => adc_sample,
        sample_valid => adc_sample_valid,
        reader_busy => adc_reader_busy,
        error_timeout => adc_error_timeout
    );

    streaming_controller_inst : entity work.streaming_controller
    generic map (
        START_BYTE => x"A5"
    )
    port map (
        clk => CLK100MHZ,
        reset_n => CPU_RESETN,
        d_sample => d_sample,
        d_sample_valid => adc_sample_valid,
        uart_tx_data_ready => ready,
        streaming_data_valid => valid,
        streaming_data => data
    );

    uart_tx_inst : entity work.uart_tx
    generic map (
        CLK_FREQ => 100_000_000, BAUDRATE => 115200
    )
    port map (
        data => data,
        valid => valid,
        clk => CLK100MHZ,
        reset_n => CPU_RESETN,
        tx => UART_TX,
        ready => ready
    );

end Behavioral;
