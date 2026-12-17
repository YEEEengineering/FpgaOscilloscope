----------------------------------------------------------------------------------
-- Company: YeeeeEngineering
-- Engineer: Niclas Collard
----------------------------------------------------------------------------------
-- range_pkg  (file: LUT.vhdl)
-- Calibration table for the scope front end: 8 ranges
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use ieee.numeric_std.all;

package range_pkg is

    constant N_RANGES : natural := 14; -- change 
    subtype range_idx_t is natural range 0 to N_RANGES - 1;

    -- Output format: signed 20 bit, input volts with 16 fractional bits.
    constant OUT_W     : natural := 20;
    constant OUT_FRAC  : natural := 16;
    constant COEF_W    : natural := 24;  -- unsigned, 16 fractional bits
    constant COEF_FRAC : natural := 16;

    -- MCP6S91 gain register codes
    constant PGA_G1 : std_logic_vector(2 downto 0) := "000";
    constant PGA_G2 : std_logic_vector(2 downto 0) := "001";

    constant ZERO_G1 : unsigned(11 downto 0) := to_unsigned(2163, 12);  -- 528 mV
    constant ZERO_G2 : unsigned(11 downto 0) := to_unsigned(2163, 12);  -- 542 mV

    type range_t is record
        pot_code  : std_logic_vector(7 downto 0);  -- AD5260 code (to SPI)
        pga_code  : std_logic_vector(2 downto 0);  -- MCP6S91 gain (to SPI)
        zero_code : unsigned(11 downto 0);         -- ADC code for 0 V input
        coef      : unsigned(COEF_W - 1 downto 0); --
    end record;

    type range_table_t is array (range_idx_t) of range_t;

    -- Index 0 = most sensitive.
    constant RANGE_TABLE : range_table_t := (
        --     pot      PGA       zero      coef                         gain    max input
        0 => (x"FF", PGA_G2, to_unsigned(2236, 12), to_unsigned(1436405, COEF_W)),  -- 1.460  (546)   0.62 Vpp  remeassure????
        1 => (x"E3", PGA_G2, to_unsigned(2236, 12), to_unsigned(1632025, COEF_W)),  -- 1.285  546 mV  0.71 Vpp  measured
        2 => (x"CA", PGA_G2, to_unsigned(2228, 12), to_unsigned(1839607, COEF_W)),  -- 1.140  544 mV  0.80 Vpp  measured
        3 => (x"B3", PGA_G2, to_unsigned(2212, 12), to_unsigned(2076388, COEF_W)),  -- 1.010  540 mV  0.91 Vpp  measured
        4 => (x"9F", PGA_G2, to_unsigned(2228, 12), to_unsigned(2330169, COEF_W)),  -- 0.900  544 mV  1.01 Vpp  measured
        5 => (x"8D", PGA_G2, to_unsigned(2228, 12), to_unsigned(2621440, COEF_W)),  -- 0.800  544 mV  1.14 Vpp  measured
        6 => (x"FF", PGA_G1, to_unsigned(2179, 12), to_unsigned(2872811, COEF_W)),  -- 0.730  532 mV  1.28 Vpp  measured
        7 => (x"E2", PGA_G1, to_unsigned(2163, 12), to_unsigned(3276800, COEF_W)),  -- 0.640  528 mV  1.47 Vpp  measured
        8  => (x"C9", PGA_G1, to_unsigned(2163, 12), to_unsigned(3679900, COEF_W)),  -- 0.570  (528)   1.66 Vpp  MODEL
        9  => (x"B4", PGA_G1, to_unsigned(2163, 12), to_unsigned(4116003, COEF_W)),  -- 0.510  (528)   1.85 Vpp  MODEL
        10 => (x"A0", PGA_G1, to_unsigned(2163, 12), to_unsigned(4639664, COEF_W)),  -- 0.452  (528)   2.09 Vpp  MODEL
        11 => (x"8F", PGA_G1, to_unsigned(2163, 12), to_unsigned(5202244, COEF_W)),  -- 0.403  (528)   2.34 Vpp  MODEL
        12 => (x"80", PGA_G1, to_unsigned(2163, 12), to_unsigned(5825511, COEF_W)),  -- 0.360  (528)   2.62 Vpp  MODEL
        13 => (x"72", PGA_G1, to_unsigned(2163, 12), to_unsigned(6558932, COEF_W))   -- 0.320  (528)   2.95 Vpp  MODEL 
    );

end package range_pkg;