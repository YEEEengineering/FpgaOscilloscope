-- Written by Martin
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity dumping_machine is
    generic (
        ADDRESS_WIDTH : integer;
        START_BYTE : std_logic_vector(7 downto 0) := x"A5"
    );
    port (
        clk : in std_logic;
        reset_n : in std_logic;

        capture_done : in std_logic;
        first_capture_address : in unsigned(ADDRESS_WIDTH - 1 downto 0);
        dump_done : out std_logic;

        address_out : out unsigned(ADDRESS_WIDTH - 1 downto 0);
        data_out : in std_logic_vector(19 downto 0);

        dumping_data : out std_logic_vector(7 downto 0);
        dumping_data_valid : out std_logic;
        uart_tx_data_ready : in std_logic
    );
end entity dumping_machine;

architecture rtl of dumping_machine is
    type state_type is (waiting, dumping);
    signal current_state : state_type;
begin

    process(clk, reset_n) is
        variable bytes_sent_in_packet : integer range 0 to 5;

    begin
        if reset_n = '0' then
            current_state <= waiting;
            dump_done <= '0';

        elsif rising_edge(clk) then
            -- Valid always zero until we get another assignment
            dumping_data_valid <= '0';
            dump_done <= '0';
            -- If capture is done
            if current_state = waiting and capture_done = '1' then
                current_state <= dumping;
                address_out <= first_capture_address;
                bytes_sent_in_packet := 0;
            -- If we are dumping and uart is ready for a new byte
            elsif current_state = dumping then
                -- If we are done with the dumping
                if address_out = first_capture_address then
                    current_state <= waiting;
                    dump_done <= '1';
                -- If we are sending packets and uart is ready for a new one
                elsif uart_tx_data_ready = '1' then
                        case bytes_sent_in_packet is
                            -- Sending the start byte
                            when 0 =>
                                dumping_data <= START_BYTE;
                            -- Sending the capture flag
                            when 1 =>
                                dumping_data <= x"01";
                            -- Sending first bits etc...
                            when 2 =>
                                -- Sign extending...
                                dumping_data <= (7 downto 4 => data_out(19)) & data_out(19 downto 16);
                            when 3 =>
                                dumping_data <= data_out(15 downto 8);
                            when 4 =>
                                dumping_data <= data_out(7 downto 0);
                            when 5 =>
                                address_out <= address_out + 1;
                                bytes_sent_in_packet := 0;
                        end case;
                        bytes_sent_in_packet := bytes_sent_in_packet + 1;
                        dumping_data_valid <= '1';
                    end if;
                end if;
            end if;

        end if;
    end process;
end architecture rtl;
