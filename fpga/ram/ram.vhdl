-- Written by Martin
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity ram is
    generic (
        DATA_WIDTH : integer;
        ADDRESS_WIDTH : INTEGER
    );

    port (
        clk : in std_logic;
        write_enable : in std_logic;
        data_in : in std_logic_vector(DATA_WIDTH - 1 downto 0);
        address_in : in unsigned(ADDRESS_WIDTH - 1 downto 0);
        data_out : out std_logic_vector(DATA_WIDTH - 1 downto 0);
        address_out : in unsigned(ADDRESS_WIDTH - 1 downto 0)
    );
end entity ram;

architecture rtl of ram is
    type memory_array is array((2**ADDRESS_WIDTH)-1 downto 0) of std_logic_vector(DATA_WIDTH - 1 downto 0);
    signal memory : memory_array;
    begin
        clock : process(clk)
        begin
            if rising_edge(clk) then
                if write_enable = '1' then
                    memory(to_integer(address_in)) <= data_in;
                end if;
                data_out <= memory(to_integer(address_out));
            end if;
        end process;
end architecture rtl;
