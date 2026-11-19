-- Created by Martin 
library ieee;
use ieee.std_logic_1164.all;
use ieee.NUMERIC_STD.all;
use std.env.finish;

entity ram_tb is
end entity;

architecture sim of ram_tb is
    constant CLK_PERIOD : time := 10 ns;   -- 10 clocks per bit
    constant ADDRESS_WIDTH : positive := 10;
    constant DATA_WIDTH : positive := 10;

    signal clk : std_logic := '1';
    signal write_enable : std_logic;
    signal data_in : std_logic_vector(DATA_WIDTH - 1 downto 0);
    signal address_in : unsigned(ADDRESS_WIDTH - 1 downto 0);
    signal data_out : std_logic_vector(DATA_WIDTH - 1 downto 0);
    signal address_out : unsigned(ADDRESS_WIDTH - 1 downto 0);

    -- Procedure for writing to a specified address
    procedure write_to_address
        (constant address : in unsigned;
        variable data : in std_logic_vector(DATA_WIDTH - 1 downto 0)
        ) is
    begin
        wait until rising_edge(clk);
        data_in <= data;
        address_in <= address;
        write_enable <= '1';
        wait until rising_edge(clk);
        write_enable <= '0';
    end procedure write_to_address;

    -- Procedure for reading from an address
    procedure read_from_address
        (constant address : in unsigned;
        variable data : out std_logic_vector(DATA_WIDTH - 1 downto 0)
        ) is
    begin
        wait until rising_edge(clk);
        address_out <= address;
        wait until rising_edge(clk);
        data := data_out;
    end procedure read_from_address;

    -- Procedure for writing and readning from an address and asserting if the
    -- reading and wring works correctly
    procedure write_read_verify (
        constant address : in unsigned;
        constant expected_data : in std_logic_vector(DATA_WIDTH - 1 downto 0)
    ) is
        variable write_data : std_logic_vector(DATA_WIDTH - 1 downto 0) := expected_data;
        variable read_data  : std_logic_vector(DATA_WIDTH - 1 downto 0);
    begin
        write_to_address(address, write_data);
        read_from_address(address, read_data);

        assert read_data = expected_data
            report "Reading and writing to address " & to_hex_string(address) &
            " failed. Expected " & to_hex_string(expected_data) & ", got " &
            to_hex_string(read_data) & "."
            severity error;
    end procedure write_read_verify;

begin
    -- Setting the clock
    clk <= not clk after CLK_PERIOD / 2;

    dut : entity work.ram
        generic map (ADDRESS_WIDTH => ADDRESS_WIDTH, DATA_WIDTH => DATA_WIDTH)
        port map (clk => clk, write_enable => write_enable, data_in => data_in,
            address_in => address_in, data_out => data_out, address_out => address_out);
    
    test : process
        variable address : unsigned (ADDRESS_WIDTH - 1 downto 0);
    begin
        -- Testing different addresses
        address := to_unsigned(1032, ADDRESS_WIDTH);
        write_read_verify(address, "00010101");
        
        address := to_unsigned(121234, ADDRESS_WIDTH);
        write_read_verify(address, "111111111111111");
        
        address := to_unsigned(112340, ADDRESS_WIDTH);
        write_read_verify(address, "001011101");
        
        address := to_unsigned(16650, ADDRESS_WIDTH);
        write_read_verify(address, "11111111111");

        address := to_unsigned(0, ADDRESS_WIDTH);
        write_read_verify(address, "0");
    end process;
end architecture;