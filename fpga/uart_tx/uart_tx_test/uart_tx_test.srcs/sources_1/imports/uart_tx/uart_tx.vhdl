-- Written by Martin
-- Claude used for error checking.

library ieee;
use ieee.std_logic_1164.all;

entity uart_tx is
    generic (
        CLK_FREQ : POSITIVE := 100_000_000;
        BAUDRATE : POSITIVE := 115_200
    );
    Port (
        data : in STD_LOGIC_VECTOR(7 downto 0);
        valid : in STD_LOGIC;
        clk : in STD_LOGIC;
        reset_n : in STD_LOGIC;
        tx : out STD_LOGIC;
        ready : out STD_LOGIC
    );
end entity uart_tx;

architecture rtl of uart_tx is
    constant clocks_per_bit : INTEGER := CLK_FREQ / BAUDRATE;
    type state_type is (waiting, sending);

    signal current_state : state_type; -- Current state we are in
    signal shifts_left : integer range 0 to 9; -- How many shifts we have until we are done
    signal value_tmp : STD_LOGIC_VECTOR (8 downto 0); -- The value we are currently shifting
    signal clocks_since_shift : integer range 0 to clocks_per_bit - 1; -- How many shift since we last shifted

    begin

    clock_high : process(clk, reset_n)
    begin
        if rising_edge(clk) then
            case current_state is
                when waiting =>
                    if valid = '1' then
                        ready <= '0';
                        value_tmp(7 downto 0) <= data; -- Value to send
                        value_tmp(8) <= '1'; -- Stop bit
                        shifts_left <= 9 ; -- stopb + data
                        clocks_since_shift <= 0;
                        current_state <= sending;

                        -- Start sending the start bit
                        tx <= '0';
                    end if;

                when sending =>
                        -- If we are done with one bit
                        if clocks_since_shift = clocks_per_bit - 1 then
                            -- If we still have shifts left
                            if shifts_left > 0 then
                                tx <= value_tmp(0);
                                -- Making the shift
                                value_tmp(7 downto 0) <= value_tmp(8 downto 1);
                                shifts_left <= shifts_left - 1;
                            else
                                ready <= '1';
                                current_state <= waiting;
                            end if;
                            clocks_since_shift <= 0;
                        else
                            clocks_since_shift <= clocks_since_shift + 1;
                        end if;
            end case;
        end if;

        if reset_n = '0' then
            current_state <= waiting;
            tx <= '1';
            ready <= '1';
        end if;
    end process;




end architecture rtl;
