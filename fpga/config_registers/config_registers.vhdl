library ieee;
use ieee.std_logic_1164.all;

entity config_registers is
    port (
        clk : in std_logic;
        reset_n : in std_logic;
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
    packet_received : process(clk, reset_n) is
    variable key : std_logic_vector(7 downto 0);
    variable current_state : state_type;
    begin
        if rx_byte_ready = '1' then
            if current_state = waiting_for_packet then
                key := rx_byte;
            elsif current_state = one_packet_received then
                -- To be expanded
                case key is 
                    when "00000000" =>
                        trigger_mode <= rx_byte(0);
                    when "00000001" =>
                        trigger_level <= rx_byte;
                    when "00000010" =>
                        force_trigger <= '1';
                end case;
            end if;
        end if;
    end process packet_received;
end architecture rtl;
