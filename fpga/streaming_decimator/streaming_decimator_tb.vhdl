LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE std.env.finish;

ENTITY streaming_decimator_tb IS
END ENTITY;

ARCHITECTURE streaming_decimator_tb_arch OF streaming_decimator_tb IS
    SIGNAL clk : STD_LOGIC := '1';
    SIGNAL reset_n : STD_LOGIC;
    SIGNAL data_in : STD_LOGIC_VECTOR(19 DOWNTO 0);
    SIGNAL data_in_valid : STD_LOGIC;
    SIGNAL data_out : STD_LOGIC_VECTOR(19 DOWNTO 0);
    SIGNAL data_out_valid : STD_LOGIC;

    SIGNAL last_data_passed : STD_LOGIC_VECTOR(19 DOWNTO 0);

    CONSTANT CLK_PERIOD : TIME := 10 ns;
    CONSTANT DECIMATION_FACTOR : INTEGER := 4;
BEGIN
    streaming_decimator_inst_4 : ENTITY work.streaming_decimator
        GENERIC MAP(
            DECIMATION_FACTOR => DECIMATION_FACTOR
        )
        PORT MAP(
            clk => clk,
            reset_n => reset_n,
            data_in => data_in,
            data_in_valid => data_in_valid,
            data_out => data_out,
            data_out_valid => data_out_valid
        );
        
    clk <= NOT clk AFTER CLK_PERIOD / 2;
    reset_n <= '0', '1' AFTER 2 * CLK_PERIOD;

    test : PROCESS IS
        PROCEDURE send_data (value : IN STD_LOGIC_VECTOR(19 DOWNTO 0)) IS
        BEGIN
            data_in_valid <= '0';
            WAIT UNTIL falling_edge(clk);
            data_in <= value;
            data_in_valid <= '1';
            WAIT UNTIL falling_edge(clk);
            data_in_valid <= '0';
        END PROCEDURE;

    BEGIN
        wait until reset_n = '1';
        send_data(x"00000");
        send_data(x"00001");
        send_data(x"00002");
        send_data(x"00003");

        ASSERT last_data_passed = x"00000"
        REPORT "Expected 0x0000. Got " & TO_HSTRING(last_data_passed)
            SEVERITY failure;

        send_data(x"55555");
        send_data(x"66666");
        send_data(x"77777");
        send_data(x"88888");

        ASSERT last_data_passed = x"55555"
        REPORT "Expected 0x55555. Got " & TO_HSTRING(last_data_passed)
            SEVERITY failure;

        report "Test finished...";
        finish;
    END PROCESS;

    capture_last_passed_data : PROCESS (clk) IS
    BEGIN
        IF rising_edge(clk) AND data_out_valid = '1' THEN
            last_data_passed <= data_out;
        END IF;
    END PROCESS;

END ARCHITECTURE;