LIBRARY ieee;
USE ieee.std_logic_1164.ALL;

ENTITY streaming_decimator IS
    GENERIC (
        DECIMATION_FACTOR : IN INTEGER
    );
    PORT (
        clk : IN STD_LOGIC;
        reset_n : IN STD_LOGIC;
        data_in : IN STD_LOGIC_VECTOR(19 DOWNTO 0);
        data_in_valid : IN STD_LOGIC;
        data_out : OUT STD_LOGIC_VECTOR(19 DOWNTO 0);
        data_out_valid : OUT STD_LOGIC
    );
END ENTITY streaming_decimator;

ARCHITECTURE streaming_decimator_arch OF streaming_decimator IS
BEGIN

    PROCESS (clk, reset_n) IS
        VARIABLE samples_to_wait_before_sending : INTEGER RANGE 0 TO DECIMATION_FACTOR;
    BEGIN
        IF reset_n = '0' THEN
            samples_to_wait_before_sending := 0;
            data_out_valid <= '0';
        ELSIF rising_edge(clk) THEN
            data_out_valid <= '0';

            -- If we are receiving new data
            IF data_in_valid = '1' THEN
                IF samples_to_wait_before_sending = 0 THEN
                    data_out <= data_in;
                    data_out_valid <= '1';
                    samples_to_wait_before_sending := DECIMATION_FACTOR; 
                END IF;
                samples_to_wait_before_sending := samples_to_wait_before_sending - 1;
            END IF;
        END IF;
    END PROCESS;
END ARCHITECTURE streaming_decimator_arch;