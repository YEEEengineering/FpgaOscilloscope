-- Written by Martin
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;

ENTITY dumping_machine IS
    GENERIC (
        ADDRESS_WIDTH : INTEGER;
        START_BYTE : STD_LOGIC_VECTOR(7 DOWNTO 0) := x"A5"
    );
    PORT (
        clk : IN STD_LOGIC;
        reset_n : IN STD_LOGIC;

        capture_done : IN STD_LOGIC;
        first_capture_address : IN unsigned(ADDRESS_WIDTH - 1 DOWNTO 0);
        dump_done : OUT STD_LOGIC;

        address_out : OUT unsigned(ADDRESS_WIDTH - 1 DOWNTO 0);
        data_out : IN STD_LOGIC_VECTOR(19 DOWNTO 0);

        dumping_data : OUT STD_LOGIC_VECTOR(7 DOWNTO 0);
        dumping_data_valid : OUT STD_LOGIC;
        uart_tx_data_ready : IN STD_LOGIC
    );
END ENTITY dumping_machine;

ARCHITECTURE rtl OF dumping_machine IS
    TYPE state_type IS (waiting, dumping);
    SIGNAL current_state : state_type;
BEGIN

    PROCESS (clk, reset_n) IS
        VARIABLE bytes_sent_in_packet : INTEGER RANGE 0 TO 4;
        VARIABLE first_capture_address_buffered : unsigned (ADDRESS_WIDTH - 1 DOWNTO 0);
    BEGIN
        IF reset_n = '0' THEN
            current_state <= waiting;
            dump_done <= '0';
            dumping_data_valid <= '0';
            address_out <= (OTHERS => '0');

        ELSIF rising_edge(clk) THEN
            -- Valid always zero until we get another assignment
            dumping_data_valid <= '0';
            dump_done <= '0';
            -- If capture is done
            IF current_state = waiting AND capture_done = '1' THEN
                current_state <= dumping;
                address_out <= first_capture_address;
                first_capture_address_buffered := first_capture_address;
                bytes_sent_in_packet := 0;
                -- If we are dumping and uart is ready for a new byte
            ELSIF current_state = dumping THEN
                -- If we are sending packets and uart is ready for a new one
                IF uart_tx_data_ready = '1' AND dumping_data_valid = '0' THEN
                    CASE bytes_sent_in_packet IS
                            -- Sending the start byte
                        WHEN 0 =>
                            dumping_data <= START_BYTE;
                            -- Sending the capture flag
                        WHEN 1 =>
                            dumping_data <= x"01";
                            -- Sending first bits etc...
                        WHEN 2 =>
                            -- Sign extending...
                            dumping_data <= std_logic_vector(resize(signed(data_out(19 DOWNTO 16)), 8));
                        WHEN 3 =>
                            dumping_data <= data_out(15 DOWNTO 8);
                        WHEN 4 =>
                            dumping_data <= data_out(7 DOWNTO 0);
                        WHEN OTHERS =>
                            NULL;
                    END CASE;

                    -- If we have sent the last byte
                    IF bytes_sent_in_packet = 4 THEN
                        bytes_sent_in_packet := 0;
                        -- If we are done with the dumping
                        IF address_out = first_capture_address_buffered - 1 THEN
                            current_state <= waiting;
                            dump_done <= '1';
                        ELSE
                            address_out <= address_out + 1;
                        END IF;
                    ELSE
                        bytes_sent_in_packet := bytes_sent_in_packet + 1;
                    END IF;

                    dumping_data_valid <= '1';
                END IF;
            END IF;
        END IF;
    END PROCESS;
END ARCHITECTURE rtl;