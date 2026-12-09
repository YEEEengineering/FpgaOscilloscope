-- Written by Martin
library ieee;
use ieee.std_logic_1164.all;
use std.env.finish;
use ieee.NUMERIC_STD.all;

entity combined_rx_registers_tb is
end entity;

architecture combined_rx_registers_tb_arch of combined_rx_registers_tb is
    constant CLK_FREQ : integer := 1_000_000;
    constant BAUDRATE : integer := 1000;
    constant CLK_PERIOD : time := 1 sec / CLK_FREQ;
    constant BIT_TIME : time := 1 sec / BAUDRATE;
    
    signal clk : std_logic := '1';
    signal reset_n : std_logic;
    signal rx : std_logic;
    signal rx_data : std_logic_vector(7 downto 0);
    signal rx_data_valid : std_logic;
    signal framing_error : std_logic;

    -- Signals from config register
    signal trigger_level : std_logic_vector(19 downto 0) := x"00000";
    signal trigger_mode : std_logic := '1';
    signal force_reset_n : std_logic := '1';
    signal force_trigger : std_logic := '0';

    type packet_type is array (0 to 4) of std_logic_vector(7 downto 0);

    -- Signals to see if force of reset has been triggered
    signal reset_triggered : std_logic := '0';
    signal force_trigger_triggered : std_logic := '0';
begin
    uart_rx_inst: entity work.uart_rx
        generic map(
        CLK_FREQ => CLK_FREQ,
        BAUDRATE => BAUDRATE
    )
     port map(
        clk => clk,
        reset_n => reset_n,
        rx => rx,
        rx_data => rx_data,
        rx_data_valid => rx_data_valid,
        framing_error => framing_error
    );

    config_registers_inst: entity work.config_registers
        generic map(
            START_BYTE => x"A5"
        )
        port map(
            clk => clk,
            reset_n => reset_n,
            rx_byte => rx_data,
            rx_byte_valid => rx_data_valid,
            trigger_level => trigger_level,
            trigger_mode => trigger_mode,
            force_reset_n => force_reset_n,
            force_trigger => force_trigger
        );

    -- Getting the clock started and reseting
    clk <= not clk after CLK_PERIOD / 2;
    reset_n <= '0', '1' after 10 ns;

    process is
    -- Sending one data to the rx
    procedure send_byte (data : in std_logic_vector(7 downto 0)) is
    begin
        rx <= '0';
        wait for BIT_TIME;
        for i in 0 to 7 loop
            rx <= data(i);
            wait for BIT_TIME;
        end loop;
        rx <= '1';
        wait for BIT_TIME;
    end procedure;

    -- Sending a complete packet
    procedure send_packet (packet : in packet_type) is
    begin
        for i in 0 to 4 loop
            send_byte(packet(i));
        end loop;
    end procedure;

    begin

        -- Setting the trigger level
        send_packet((x"A5", x"00", x"fa", x"bc", x"de"));
        assert trigger_level = x"abcde" report "Failed to set trigger level. Expected abcde, got "
            & to_hex_string(trigger_level)
            severity failure;
        
        -- Setting the trigger mode
        send_packet((x"A5", x"01", x"00", x"00", x"01"));
        assert trigger_mode = '1'
            report "Failed to set trigger mode. Expected 1, got "
            & to_hex_string(trigger_level)
            severity failure;

        -- Asserting if a trigger has been triggered
        assert reset_triggered = '0' and force_trigger_triggered = '0' 
            report "Reset or trigger triggered when not supposed to."
            severity failure;

        -- Testing the reset
        send_packet((x"A5", x"02", x"00", x"00", x"00"));
        assert reset_triggered = '1'
            report "Reset did not get triggered."
            severity failure;

        -- Testing the force trigger
        send_packet((x"A5", x"03", x"00", x"00", x"00"));
        assert force_trigger_triggered = '1'
            report "Force trigger did not get triggered."
            severity failure;

        report "All tests passed";
        finish;
    end process;

    -- Process to set the reset triggered flag
    process(force_reset_n) is
    begin
        if falling_edge(force_reset_n) then
            reset_triggered <= '1';
        end if;
    end process;

    -- process to set the force trigger triggered flag
    process(force_trigger) is
    begin
        if rising_edge(force_trigger) then
            force_trigger_triggered <= '1';
        end if;
    end process;
end architecture combined_rx_registers_tb_arch;