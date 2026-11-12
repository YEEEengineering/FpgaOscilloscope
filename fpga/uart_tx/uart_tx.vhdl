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
    begin
    clock_high : process(clk)
    variable shifts_left : integer range 0 to 7; -- How many shifts we have until we are done
    variable value_tmp : STD_LOGIC_VECTOR (7 downto 0); -- The value we are currently shifting
    variable clocks_since_shift : integer range 0 to 900; -- How many shift since we last shifted
    begin
        if rising_edge(clk) then
            
        end if;
    end process;




end architecture rtl;
