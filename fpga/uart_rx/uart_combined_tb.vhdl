-- Written by Martin
library ieee;
use ieee.std_logic_1164.all;
use std.env.finish;
use ieee.NUMERIC_STD.all;

entity uart_combined_tb is
end entity;

architecture uart_combined_tb_arch of uart_combined_tb is
    constant CLK_FREQ : integer := 1_000_000;
    constant BAUDRATE : integer := 1000;
    constant CLK_PERIOD : time := 1 sec / CLK_FREQ;

    signal data_line : std_logic;
    signal clk : std_logic := '1';
    signal reset_n : std_logic;
    signal data_in : std_logic_vector(7 downto 0);
    signal data_out : std_logic_vector(7 downto 0);
    signal data_out_valid : std_logic;
    signal data_in_ready : std_logic := '0';
    signal data_in_valid : std_logic;
    signal framing_error : std_logic;
begin
    uart_rx_inst: entity work.uart_rx
     generic map(
        CLK_FREQ => CLK_FREQ,
        BAUDRATE => BAUDRATE
    )
     port map(
        clk => clk,
        reset_n => reset_n,
        rx => data_line,
        rx_data => data_out,
        rx_data_valid => data_out_valid,
        framing_error => framing_error
    );

    uart_tx_inst: entity work.uart_tx
     generic map(
        CLK_FREQ => CLK_FREQ,
        BAUDRATE => BAUDRATE
    )
     port map(
        data => data_in,
        valid => data_in_valid,
        clk => clk,
        reset_n => reset_n,
        tx => data_line,
        ready => data_in_ready
    );

    -- Getting the clock started and reseting
    clk <= not clk after CLK_PERIOD / 2;
    reset_n <= '0', '1' after 10 ns;

    process is
        -- Sending a byte
        procedure send (data : in std_logic_vector(7 downto 0)) is
        begin
            wait until rising_edge(clk) and data_in_ready = '1';
            data_in <= data;
            data_in_valid <= '1';
            wait until rising_edge(clk);
            data_in_valid <= '0';
        end procedure;
        
        -- Reading the next byte
        procedure read (data : out std_logic_vector(7 downto 0)) is
        begin
            wait until rising_edge(clk) and data_out_valid = '1';
            data := data_out;
        end procedure;

        -- Procedure for sending, receiving and asserting
        procedure send_and_receive(data : in std_logic_vector(7 downto 0)) is
            variable read_data : std_logic_vector(7 downto 0);
        begin
            send(data);
            read(read_data);
            assert data = read_data
                report "Sending and receiving " & to_hex_string(data) & " failed. Received " & to_hex_string(read_data) & "."
                severity error;
        end procedure;
    begin
        -- Testing all possible combinations
        for i in 0 to 255 loop
            send_and_receive(std_logic_vector(to_unsigned(i, 8)));
        end loop;
        report "Test done...";
        finish;
    end process;

end architecture uart_combined_tb_arch;