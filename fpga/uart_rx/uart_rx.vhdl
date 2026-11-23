-- Written by Martin
library ieee;
use ieee.std_logic_1164.all;

entity uart_rx is
    generic (
        CLK_FREQ : POSITIVE := 100_000_000;
        BAUDRATE : POSITIVE := 115_200
    );
    port (
        clk : in std_logic;
        reset_n : in std_logic;
        rx : in std_logic;
        rx_data : out std_logic_vector(7 downto 0);
        rx_data_valid : out std_logic;
        framing_error : out std_logic
    );
end entity uart_rx;

architecture rtl of uart_rx is
    constant clocks_per_bit : INTEGER := CLK_FREQ / BAUDRATE;
    type state_type is (idle, getting_timing, getting_data);
begin
    data : process(clk, reset_n) is
    variable current_state : state_type;
    variable clocks_since_start_bit : integer;
    variable clocks_since_last_data_bit : integer;
    variable bits_read : integer;
    variable data : std_logic_vector(7 downto 0);
    begin
        if rising_edge(clk) then
            case current_state is
                when idle =>
                    rx_data_valid <= '0';
                    if rx = '0' then
                        clocks_since_start_bit := 0;
                        current_state := getting_timing;
                    end if;

                when getting_timing =>
                    clocks_since_start_bit := clocks_since_start_bit + 1;
                    if clocks_since_start_bit = clocks_per_bit / 2 then
                        bits_read := 0;
                        clocks_since_last_data_bit := 0;
                        current_state := getting_data;
                    end if;
                
                when getting_data =>
                    clocks_since_last_data_bit := clocks_since_last_data_bit + 1;
                    if clocks_since_last_data_bit = clocks_per_bit - 1 then
                        clocks_since_last_data_bit := 0;
                        if bits_read = 8 then
                            if rx = '1' then
                                current_state := idle;
                                rx_data <= data;
                                rx_data_valid <= '1';
                            else
                                framing_error <= '1';
                                current_state := idle;
                            end if;
                        else
                            -- Shift the data up
                            data(6 downto 0) := data(7 downto 1);
                            data(7) := rx;
                            bits_read := bits_read + 1;
                        end if;
                    end if;
            end case;
        end if;

        if reset_n = '0' then
            current_state := idle; 
            clocks_since_start_bit := 0;
            clocks_since_last_data_bit := 0;
            rx_data_valid <= '0';
        end if;
    end process data;
end architecture rtl;