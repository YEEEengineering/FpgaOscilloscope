LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;
ENTITY mock_ram IS
    GENERIC (
        ADDRESS_WIDTH : INTEGER
    );

    PORT (
        clk : IN STD_LOGIC;
        write_enable : IN STD_LOGIC;
        data_in : IN STD_LOGIC_VECTOR(19 DOWNTO 0);
        address_in : IN unsigned(ADDRESS_WIDTH - 1 DOWNTO 0);
        data_out : OUT STD_LOGIC_VECTOR(19 DOWNTO 0);
        address_out : IN unsigned(ADDRESS_WIDTH - 1 DOWNTO 0)
    );
END ENTITY mock_ram;

ARCHITECTURE sim OF mock_ram IS
BEGIN
    read : PROCESS (clk)
    BEGIN
        IF rising_edge(clk) THEN
            data_out <= STD_LOGIC_VECTOR(resize(address_out, 20));
        END IF;
    END PROCESS;
END ARCHITECTURE sim;