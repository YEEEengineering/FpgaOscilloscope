library ieee;
use ieee.std_logic_1164.all;

entity config_registers is
    port (
        rx_byte : in std_logic_vector (7 downto 0);
        rx_byte_ready : in std_logic;
        trigger_mode : out std_logic; -- 1 if rising, 2 if falling
        trigger_level : out std_logic_vector(16 downto 0); -- Sets the trigger level to be used in the trigger detector
        force_trigger : out std_logic -- Set for one clock cycle to force a capture
    );
end entity config_registers;

architecture rtl of config_registers is
type state_type is (waiting_for_packet, one_packet_received, two_packets_received);
begin
    


end architecture rtl;
