-- Created by Martin 
-- Claude used for generating the test bench. It has been read thro and is understood by.
library ieee;
use ieee.std_logic_1164.all;
use std.env.finish;

entity uart_tx_tb is
end entity;

architecture sim of uart_tx_tb is
    constant CLK_PERIOD : time := 10 ns;
    constant BIT_TIME : time := 10 * CLK_PERIOD;   -- 10 clocks per bit

    signal clk : std_logic := '0';
    signal reset_n : std_logic := '0';
    signal data : std_logic_vector(7 downto 0) := (others => '0');
    signal valid : std_logic := '0';
    signal tx, ready : std_logic;
begin
    clk <= not clk after CLK_PERIOD / 2;

    dut : entity work.uart_tx
        generic map (CLK_FREQ => 1_152_000, BAUDRATE => 115_200)
        port map (data => data, valid => valid, clk => clk,
                  reset_n => reset_n, tx => tx, ready => ready);

    process
        procedure send_and_check (byte : std_logic_vector(7 downto 0)) is
            variable got : std_logic_vector(7 downto 0);
        begin
            wait until rising_edge(clk) and ready = '1';
            data <= byte;
            valid <= '1';
            wait until rising_edge(clk);
            valid <= '0';

            wait until tx = '0';                 -- start bit begins
            wait for BIT_TIME / 2;
            assert tx = '0' report "bad start bit" severity failure;
            for i in 0 to 7 loop                 -- LSB first
                wait for BIT_TIME;
                got(i) := tx;
            end loop;
            wait for BIT_TIME;
            assert tx = '1' report "bad stop bit" severity failure;
            assert got = byte report "wrong byte received" severity failure;
        end procedure;
    begin
        wait for 5 * CLK_PERIOD;
        reset_n <= '1';
        wait until rising_edge(clk);
        assert tx = '1' report "line not idle high" severity failure;

        send_and_check(x"00");
        send_and_check(x"FF");
        send_and_check(x"55");
        send_and_check(x"01");   -- catches reversed bit order
        send_and_check(x"80");

        report "uart_tx: all tests passed";
        finish;
    end process;
end architecture;