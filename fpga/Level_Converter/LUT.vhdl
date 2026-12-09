----------------------------------------------------------------------------------
-- Company: YeeeeEngineering
-- Engineer: Niclas Collard
----------------------------------------------------------------------------------
-- range_pkg  (file: LUT.vhdl)
-- Calibration table for the scope front end: 8 ranges, 1 dB apart.
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use ieee.numeric_std.all;

package range_pkg is

    constant N_RANGES : natural := 8; -- change if more will be added
    subtype range_idx_t is natural range 0 to N_RANGES - 1;

    -- Output format: signed 20 bit, input volts with 16 fractional bits.
    -- Range +/-8 V, LSB = 15.26 uV.
    constant OUT_W     : natural := 20;
    constant OUT_FRAC  : natural := 16;
    constant COEF_W    : natural := 24;  -- unsigned, 16 fractional bits
    constant COEF_FRAC : natural := 16;

    -- MCP6S91 gain register codes
    constant PGA_G1 : std_logic_vector(2 downto 0) := "000";
    constant PGA_G2 : std_logic_vector(2 downto 0) := "001";

    constant ZERO_G1 : unsigned(11 downto 0) := to_unsigned(2163, 12);  -- 528 mV
    constant ZERO_G2 : unsigned(11 downto 0) := to_unsigned(2220, 12);  -- 542 mV

    type range_t is record
        pot_code  : std_logic_vector(7 downto 0);  -- AD5260 code (to SPI)
        pga_code  : std_logic_vector(2 downto 0);  -- MCP6S91 gain (to SPI)
        zero_code : unsigned(11 downto 0);         -- ADC code for 0 V input
        coef      : unsigned(COEF_W - 1 downto 0); -- 32/gain * 2^16
    end record;

    type range_table_t is array (range_idx_t) of range_t;

    -- Index 0 = most sensitive. Each step is about 1 dB less gain.
    constant RANGE_TABLE : range_table_t := (
        --     pot      PGA       zero      coef                         gain    max input
        0 => (x"FF", PGA_G2, ZERO_G2, to_unsigned(2995931, COEF_W)),  -- 0.700   1.31 Vpp  measured
        1 => (x"E3", PGA_G2, ZERO_G2, to_unsigned(3357876, COEF_W)),  -- 0.625   1.47 Vpp  MODEL
        2 => (x"CA", PGA_G2, ZERO_G2, to_unsigned(3763518, COEF_W)),  -- 0.557   1.64 Vpp  MODEL
        3 => (x"B3", PGA_G2, ZERO_G2, to_unsigned(4234090, COEF_W)),  -- 0.495   1.85 Vpp  MODEL
        4 => (x"9F", PGA_G2, ZERO_G2, to_unsigned(4750605, COEF_W)),  -- 0.441   2.08 Vpp  MODEL
        5 => (x"8D", PGA_G2, ZERO_G2, to_unsigned(5336504, COEF_W)),  -- 0.393   2.33 Vpp  MODEL
        6 => (x"FF", PGA_G1, ZERO_G1, to_unsigned(5957818, COEF_W)),  -- 0.352   2.68 Vpp  measured
        7 => (x"E2", PGA_G1, ZERO_G1, to_unsigned(6706508, COEF_W))   -- 0.313   3.02 Vpp  MODEL
    );

end package range_pkg;