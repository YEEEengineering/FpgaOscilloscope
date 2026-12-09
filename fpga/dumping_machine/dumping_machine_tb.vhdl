LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;
USE std.env.finish;

ENTITY dumping_machine_tb IS
END ENTITY;

ARCHITECTURE sim OF dumping_machine_tb IS
    CONSTANT CLK_PERIOD : TIME := 10 ns;
    CONSTANT ADDRESS_WIDTH : POSITIVE := 3;
    CONSTANT START_BYTE : STD_LOGIC_VECTOR(7 DOWNTO 0) := x"A5";
    CONSTANT FIRST_ADDRESS : unsigned := to_unsigned(5, ADDRESS_WIDTH);

    SIGNAL clk : STD_LOGIC := '0';
    SIGNAL reset_n : STD_LOGIC := '0';

    SIGNAL capture_done : STD_LOGIC := '0';
    SIGNAL first_capture_address : unsigned(ADDRESS_WIDTH - 1 DOWNTO 0) := FIRST_ADDRESS;
    SIGNAL dump_done : STD_LOGIC;

    SIGNAL address_out : unsigned(ADDRESS_WIDTH - 1 DOWNTO 0);
    SIGNAL data_out : STD_LOGIC_VECTOR(19 DOWNTO 0);

    SIGNAL dumping_data : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL dumping_data_valid : STD_LOGIC;
    SIGNAL uart_tx_data_ready : STD_LOGIC := '1';
BEGIN
    clk <= NOT clk AFTER CLK_PERIOD / 2;
    reset_n <= '0', '1' AFTER 2 * CLK_PERIOD;

    data_out <= STD_LOGIC_VECTOR(resize(address_out, 20));

    dut : ENTITY work.dumping_machine
        GENERIC MAP(ADDRESS_WIDTH => ADDRESS_WIDTH, START_BYTE => START_BYTE)
        PORT MAP(
            clk => clk,
            reset_n => reset_n,
            capture_done => capture_done,
            first_capture_address => first_capture_address,
            dump_done => dump_done,
            address_out => address_out,
            data_out => data_out,
            dumping_data => dumping_data,
            dumping_data_valid => dumping_data_valid,
            uart_tx_data_ready => uart_tx_data_ready
        );

    test : PROCESS IS
        -- Wait for the next valid byte and compare it
        PROCEDURE check_byte(expected : STD_LOGIC_VECTOR(7 DOWNTO 0)) IS
        BEGIN
            WAIT UNTIL rising_edge(clk) AND dumping_data_valid = '1';
            ASSERT dumping_data = expected
                REPORT "Got 0x" & to_hex_string(dumping_data) & ", expected 0x" & to_hex_string(expected)
                SEVERITY failure;
        END PROCEDURE;

        VARIABLE addr : unsigned(ADDRESS_WIDTH - 1 DOWNTO 0);
    BEGIN
        WAIT UNTIL reset_n = '1';
        WAIT UNTIL rising_edge(clk);

        -- Start the dump
        capture_done <= '1';
        WAIT UNTIL rising_edge(clk);
        capture_done <= '0';

        addr := FIRST_ADDRESS;
        FOR i IN 0 TO 2 ** ADDRESS_WIDTH - 1 LOOP
            check_byte(START_BYTE);
            check_byte(x"01");
            check_byte(x"00");
            check_byte(x"00");
            check_byte(STD_LOGIC_VECTOR(resize(addr, 8)));
            addr := addr + 1;
        END LOOP;

        ASSERT dump_done = '1'
        REPORT "dump_done not set after last byte"
        SEVERITY failure;

        REPORT "Tests passed";
        finish;
    END PROCESS;
END ARCHITECTURE sim;
