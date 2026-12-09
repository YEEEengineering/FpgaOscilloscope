----------------------------------------------------------------------------------
-- Company: YeeeeEngineering
-- Engineer: Niclas Collard
-- 
-- Create Date: 11/23/2026 03:53:52 PM
-- Design Name: 
-- Module Name: Level_Converter - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: 
-- 
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use ieee.numeric_std.all;
use work.range_pkg.all;

entity Level_Converter is
    port (
        clk_100mhz       : in  std_logic; 
        reset            : in  std_logic;  -- active high
        -- From the ADC interface
        sample           : in  std_logic_vector(11 downto 0);  -- 12-bit unsigned XADC code
        -- From the AGC: index into RANGE_TABLE
        range_sel        : in  range_idx_t;
        sample_valid     : in  std_logic;  -- connect to the AGC's sample_val_out
        -- Down the pipe
        Sample_out       : out std_logic_vector(OUT_W - 1 downto 0);  -- signed volts, 4 int (incl sign) + 16 frac bits
        Sample_out_valid : out std_logic;  -- High when Sample_out is valid
        clip             : out std_logic   -- '1' when the ADC was at 0 or full scale
    );
end entity Level_Converter;

architecture rtl of Level_Converter is

    constant DIFF_W : natural := 13;                -- signed (sample - zero)
    constant PROD_W : natural := DIFF_W + COEF_W + 1;  -- 38
    constant OUT_FRAC_BITS : natural := 16;            -- fractional bits in Sample_out
    -- Coefficients give Vin * 2^17 after dropping COEF_FRAC bits, so drop one more
    constant SHIFT   : natural := COEF_FRAC + (17 - OUT_FRAC_BITS);  -- 17
    constant SHIFT_W : natural := PROD_W - SHIFT;                    -- 21

    constant OUT_MAX : signed(SHIFT_W - 1 downto 0) := to_signed( 2**(OUT_W - 1) - 1, SHIFT_W);
    constant OUT_MIN : signed(SHIFT_W - 1 downto 0) := to_signed(-2**(OUT_W - 1),     SHIFT_W);
    constant ROUND_C : signed(PROD_W - 1 downto 0)  := to_signed(2**(SHIFT - 1),      PROD_W);

    -- S1
    signal diff_r  : signed(DIFF_W - 1 downto 0)   := (others => '0');
    signal coef_r  : unsigned(COEF_W - 1 downto 0) := (others => '0');
    signal valid1  : std_logic := '0';
    signal clip1   : std_logic := '0'; -- clip flag for stage 1
    -- S2
    signal prod_r  : signed(PROD_W - 1 downto 0)   := (others => '0');
    signal valid2  : std_logic := '0';
    signal clip2   : std_logic := '0'; -- clip flag for stage 2
    -- S3
    signal out_r   : signed(OUT_W - 1 downto 0)    := (others => '0');
    signal valid3  : std_logic := '0';
    signal clip3   : std_logic := '0'; -- clip flag for stage 3

begin

    process (clk_100mhz)
        variable rounded : signed(PROD_W - 1 downto 0);
        variable shifted : signed(SHIFT_W - 1 downto 0);
    begin
        if rising_edge(clk_100mhz) then
            if reset = '1' then
                valid1 <= '0';
                valid2 <= '0';
                valid3 <= '0';
                clip1  <= '0';
                clip2  <= '0';
                clip3  <= '0';
            else
                -- S1 offset removal look up coefficient for this sample range
                valid1 <= sample_valid;
                if sample_valid = '1' then
                    diff_r <= signed(resize(unsigned(sample), DIFF_W)) -- turns sample into signed to make sub easy
                            - signed(resize(RANGE_TABLE(range_sel).zero_code, DIFF_W)); -- removes the offset
                    coef_r <= RANGE_TABLE(range_sel).coef;
                    if sample = x"FFF" or sample = x"000" then
                        clip1 <= '1';
                    else
                        clip1 <= '0';
                    end if;
                end if;

                -- S2 multply (coef made signed with a leading '0')
                valid2 <= valid1;
                clip2  <= clip1;
                if valid1 = '1' then
                    prod_r <= diff_r * signed('0' & coef_r); --multiply by scale factor
                end if;

                -- S3 round to nearest. drop 17 bits. saturate to 20 bits
                valid3 <= valid2;
                if valid2 = '1' then
                    rounded := prod_r + ROUND_C; --drops bits and rounds to nearest
                    shifted := rounded(PROD_W - 1 downto SHIFT); -- divide by 2 drop bits
                    if shifted > OUT_MAX then -- check if too big or too small to fit in 20 bits
                        out_r <= OUT_MAX(OUT_W - 1 downto 0);
                    elsif shifted < OUT_MIN then
                        out_r <= OUT_MIN(OUT_W - 1 downto 0);
                    else
                        out_r <= shifted(OUT_W - 1 downto 0);
                    end if;
                    clip3 <= clip2;
                end if;
            end if;
        end if;
    end process;

    Sample_out       <= std_logic_vector(out_r);
    Sample_out_valid <= valid3;
    clip             <= clip3;

end architecture rtl;