library ieee;
use ieee.std_logic_1164.all;

entity config_registers is
    port (
        rx_byte : in std_logic_vector (7 downto 0);
        rx_byte_ready : in std_logic
    );
end entity config_registers;

architecture rtl of config_registers is
begin
end architecture rtl;
