library ieee;
use ieee.std_logic_1164.all;

entity uart_rx is
    port (
        clk : in std_logic;
        reset_n : in std_logic;
        rx : in std_logic
    );
end entity uart_rx;

architecture rtl of uart_rx is
    type state_type is ();
        
begin
    

end architecture rtl;
