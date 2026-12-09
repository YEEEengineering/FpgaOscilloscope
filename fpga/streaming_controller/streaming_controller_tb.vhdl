LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;
USE std.env.finish;

ENTITY streaming_controller_tb IS
END ENTITY;

ARCHITECTURE sim OF streaming_controller_tb IS
    CONSTANT CLK_PERIOD : TIME := 10 ns;
    CONSTANT START_BYTE : STD_LOGIC_VECTOR(7 DOWNTO 0) := x"A5";

    SIGNAL clk : STD_LOGIC := '0';
    SIGNAL reset_n : STD_LOGIC := '0';
    SIGNAL d_sample : STD_LOGIC_VECTOR(19 DOWNTO 0) := (OTHERS => '0');
    SIGNAL d_sample_valid : STD_LOGIC := '0';
    SIGNAL uart_tx_data_ready : STD_LOGIC := '1';
    SIGNAL streaming_data_valid : STD_LOGIC;
    SIGNAL streaming_data : STD_LOGIC_VECTOR(7 DOWNTO 0);

BEGIN
    clk <= NOT clk AFTER CLK_PERIOD / 2;
    reset_n <= '0', '1' AFTER 2 * CLK_PERIOD;

    dut : ENTITY work.streaming_controller
        GENERIC MAP(START_BYTE => START_BYTE)
        PORT MAP(
            clk => clk,
            reset_n => reset_n,
            d_sample => d_sample,
            d_sample_valid => d_sample_valid,
            uart_tx_data_ready => uart_tx_data_ready,
            streaming_data_valid => streaming_data_valid,
            streaming_data => streaming_data
        );

    test : PROCESS IS
        -- Wait for the next valid byte and compare it
        PROCEDURE check_byte(expected : STD_LOGIC_VECTOR(7 DOWNTO 0)) IS
        BEGIN
            WAIT UNTIL rising_edge(clk) AND streaming_data_valid = '1';
            ASSERT streaming_data = expected
            REPORT "Got 0x" & to_hex_string(streaming_Data) & ", expected 0x" & to_hex_string(expected)
                SEVERITY failure;
        END PROCEDURE;

        -- Procedure for checking that a packet is crafted correctly
        PROCEDURE check_packet(data : STD_LOGIC_VECTOR(19 DOWNTO 0)) IS
        BEGIN
            wait until falling_edge(clk);
            d_sample <= data;
            d_sample_valid <= '1';
            wait until falling_edge(clk);
            d_sample_valid <= '0';
            -- Check start bytes
            check_byte(START_BYTE);
            -- Check isCapture flag
            check_byte(x"00");
            -- Check the highest bits are sign extended and the other packets
            check_byte(STD_LOGIC_VECTOR(resize(signed(data(19 DOWNTO 16)), 8)));
            check_byte(data(15 DOWNTO 8));
            check_byte(data(7 DOWNTO 0));
        END PROCEDURE;

    BEGIN
        WAIT UNTIL reset_n = '1';
        check_packet(x"12345");
        check_packet(x"54321");
        check_packet(x"00000");
        check_packet(x"fffff");
        check_packet(x"f0f0f");
        check_packet(x"0f0f0");
        REPORT "Tests passed";
        finish;
    END PROCESS;
END ARCHITECTURE sim;