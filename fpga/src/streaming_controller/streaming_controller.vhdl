LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;

ENTITY streaming_controller IS
    GENERIC (
        START_BYTE : STD_LOGIC_VECTOR(7 DOWNTO 0)
    );
    PORT (
        clk : IN STD_LOGIC;
        reset_n : IN STD_LOGIC;
        d_sample : IN STD_LOGIC_VECTOR(19 DOWNTO 0);
        d_sample_valid : IN STD_LOGIC;
        uart_tx_data_ready : IN STD_LOGIC;
        streaming_data_valid : OUT STD_LOGIC;
        streaming_data : OUT STD_LOGIC_VECTOR(7 DOWNTO 0)
    );
END ENTITY;

ARCHITECTURE rtl OF streaming_controller IS
    TYPE state_type IS (waiting, sending_packet);
    SIGNAL current_state : state_type;
    SIGNAL current_data : STD_LOGIC_VECTOR(19 DOWNTO 0);
BEGIN

    PROCESS (clk, reset_n) IS
        VARIABLE bytes_sent_in_packet : INTEGER RANGE 0 TO 4;
    BEGIN
        IF reset_n = '0' THEN
            current_state <= waiting;
            streaming_data_valid <= '0';
            streaming_data <= (OTHERS => '0');

        ELSIF rising_edge(clk) THEN
            -- Valid always zero until we get another assignment
            streaming_data_valid <= '0';
            -- If capture is done
            IF current_state = waiting AND d_sample_valid = '1' THEN
                current_state <= sending_packet;
                current_data <= d_sample;
                bytes_sent_in_packet := 0;
                -- If we are dumping and uart is ready for a new byte
            ELSIF current_state = sending_packet THEN
                -- If we are sending packets and uart is ready for a new one
                IF uart_tx_data_ready = '1' AND streaming_data_valid = '0' THEN
                    CASE bytes_sent_in_packet IS
                            -- Sending the start byte
                        WHEN 0 =>
                            streaming_data <= START_BYTE;
                            -- Sending the capture flag
                        WHEN 1 =>
                            streaming_data <= x"00";
                            -- Sending first bits etc...
                        WHEN 2 =>
                            -- Sign extending...
                            streaming_data <= STD_LOGIC_VECTOR(resize(signed(current_data(19 DOWNTO 16)), 8));
                        WHEN 3 =>
                            streaming_data <= current_data(15 DOWNTO 8);
                        WHEN 4 =>
                            streaming_data <= current_data(7 DOWNTO 0);
                        WHEN OTHERS =>
                            NULL;
                    END CASE;

                    -- If we have sent the last byte
                    IF bytes_sent_in_packet = 4 THEN
                        current_state <= waiting;
                    ELSE
                        bytes_sent_in_packet := bytes_sent_in_packet + 1;
                    END IF;
                    streaming_data_valid <= '1';
                END IF;
            END IF;
        END IF;
    END PROCESS;
END ARCHITECTURE rtl;