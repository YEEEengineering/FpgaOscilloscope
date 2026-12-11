-- Written by Martin
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity config_registers is
    generic (
        START_BYTE : std_logic_vector(7 downto 0) := x"A5"
    );
    port (
        clk : in std_logic;
        reset_n : in std_logic;
        rx_byte : in std_logic_vector (7 downto 0);
        rx_byte_valid : in std_logic;
        
        -- 0 if rising, 1 if falling
        trigger_mode : out std_logic;
        
        -- The current trigger level. Set using the 20bit fixed point format.
        trigger_level : out std_logic_vector(19 downto 0);
        
        -- Enabling or disabling the trigger detector
        trigger_enabled : out std_logic;
        
        -- Set for one clock edge when a force message has been received
        force_trigger : out std_logic;

        -- Signal for the force reset
        force_reset_n : out std_logic
    );
end entity config_registers;

architecture rtl of config_registers is
    -- Type for the current state we are in
    type state_type is (waiting_for_frame, receiving_frame);
    -- Structure for the received bytes in a frame
    type received_bytes_array_type is array (0 to 3) of std_logic_vector(7 downto 0);
    signal current_state : state_type;
begin
    packet_received : process(clk, reset_n) is
    -- Stores the first received packet AFTER the start byte
    variable received_bytes_array : received_bytes_array_type;
    -- The index of the next received byte
    variable next_byte_index : integer range 0 to 3;
    begin
        if reset_n = '0' then
            current_state <= waiting_for_frame;
            trigger_mode <= '0';
            trigger_level <= x"00000";
            trigger_enabled <= '1';
            force_trigger <= '0';
            force_reset_n <= '1';

        elsif rising_edge(clk) then
            force_reset_n <= '1';
            force_trigger <= '0';
            if rx_byte_valid = '1' then
                -- If we are waiting and then receive the frame start byte. If the start byte is not received
                -- We ignore the packet
                if current_state = waiting_for_frame and rx_byte = START_BYTE then
                    current_state <= receiving_frame;
                    next_byte_index := 0;
                end if;
                if current_state = receiving_frame then
                    received_bytes_array(next_byte_index) := rx_byte;
                    -- If we are done
                    if next_byte_index = 3 then
                        current_state <= waiting_for_frame;
                        -- Case statement for the key
                        case received_bytes_array(0) is
                            -- Changing the trigger value
                            when x"00" =>
                                trigger_level(19 downto 16) <= received_bytes_array(1)(3 downto 0);
                                trigger_level(15 downto 8) <= received_bytes_array(2);
                                trigger_level(7 downto 0) <= received_bytes_array(3);
                        
                            -- Changing the trigger mode
                            when x"01" =>
                                trigger_mode <= received_bytes_array(3)(0);

                            -- Force reset
                            when x"02" =>
                                force_reset_n <= '0';

                            -- Force trigger
                            when x"03" =>
                                force_trigger <= '1';
                            
                            when x"04" =>
                                trigger_enabled <= received_bytes_array(3)(0);

                            when others =>
                                null;
                        end case;
                    else
                        next_byte_index := next_byte_index + 1;
                    end if;
                end if;
            end if;
        end if;
    end process packet_received;
end architecture rtl;
