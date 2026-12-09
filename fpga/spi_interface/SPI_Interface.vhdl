<<<<<<< HEAD:fpga/spi_interface/SPI_Interface.vhdl
----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 11/23/2026 03:53:52 PM
-- Design Name: 
-- Module Name: SPI_PGA_ATT - Behavioral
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

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;
-- Gain codes (linear (not in db))
-- 000 = 1
-- 001 = 2
-- 010 = 4
-- 011 = 5
-- 100 = 8
-- 101 = 10
-- 110 = 16
-- 111 = 32
--Atten codes
-- ...

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity SPI_PGA_ATT is
     generic(
     CLK_div : positive := 50                          -- 100 MHz / (2*50) = 1 MHz SCLK
     );
     port (
     clk : in std_logic;
     PGA_CLK : out std_logic;
     PGA_CS : out std_logic;
     PGA_SI : out std_logic;
     POT_CLK : out std_logic;
     POT_CS : out std_logic;
     POT_SI : out std_logic;
     Selected_Gain : in std_logic_vector(2 downto 0);  -- MCP6S91 gain code
     Selected_Atten : in std_logic_vector(7 downto 0); -- AD5260 wiper position
     Gain : in std_logic;                              -- pulse: send Selected_Gain
     atten : in std_logic;                             -- pulse: send Selected_Atten
     busy : out std_logic                              -- '1' while a frame is being sent
     );
end SPI_PGA_ATT;

architecture rtl of SPI_PGA_ATT is

  type state_t is (IDLE, SHIFT, GAP);
  signal state : state_t := IDLE;

  signal tick_cnt : integer range 0 to CLK_div-1 := 0; -- counts 0 to 49 makes 500 ns half period
  signal shreg    : std_logic_vector(15 downto 0) := (others => '0'); -- reg holding the frame (turbs frame into serial bits)
  signal bit_cnt  : integer range 0 to 16 := 0; -- counts how many bits left to serialize
  signal sclk_r   : std_logic := '0'; -- spi clock
  signal cs_pga_r : std_logic := '1'; -- pga chip select
  signal cs_pot_r : std_logic := '1'; -- pot chip select

begin

  process(clk) -- runs when clk changes
  begin
    if rising_edge(clk) then --on positive clock edge
      case state is

        when IDLE => -- waiting for request
          tick_cnt <= 0; -- keep timer
          sclk_r   <= '0'; -- 
          if Gain = '1' then -- req to change gain
            shreg    <= x"40" & "00000" & Selected_Gain; -- write gain instruction + gain byte
            bit_cnt  <= 16; -- pga takes double frame
            cs_pga_r <= '0'; -- chip select on PGA goes low
            state    <= SHIFT; -- change state
          elsif atten = '1' then -- req to change gain 
            shreg    <= Selected_Atten & x"00"; -- 8 bits placed in the top byte
            bit_cnt  <= 8;  -- POT takes single frame
            cs_pot_r <= '0'; -- chip select low
            state    <= SHIFT; -- change state
          end if;

        when SHIFT => -- sending bits now
          if tick_cnt = CLK_div-1 then  -- every half SCLK period
            tick_cnt <= 0; -- keep timer
            if sclk_r = '0' then -- SCKL is low?
              if bit_cnt = 0 then  -- all bits sent => raise CS
                cs_pga_r <= '1'; --chip select pga high ie frame done
                cs_pot_r <= '1'; --chip select pot high ie frame done
                state    <= GAP; -- change state
              else
                sclk_r <= '1';   -- rising edge chip samples SI
              end if;
            else
              sclk_r  <= '0'; -- falling edge: next bit onto SI
              shreg   <= shreg(14 downto 0) & '0'; --send another bit to SI 
              bit_cnt <= bit_cnt - 1; -- dec bits left 
            end if;
          else
            tick_cnt <= tick_cnt + 1; --keep timer
          end if;

        when GAP =>   -- keep CS high a while before next frame
          if tick_cnt = CLK_div-1 then -- 500 ns passed yet?
            tick_cnt <= 0; -- if yes reset timer 
            state    <= IDLE; -- ready for new request
          else
            tick_cnt <= tick_cnt + 1; -- no inc the timer
          end if;

      end case;
    end if;
  end process;

  -- SCLK and data go to both chips. only the one with chip select low listens
  PGA_CLK <= sclk_r;
  POT_CLK <= sclk_r;
  PGA_SI  <= shreg(15);
  POT_SI  <= shreg(15);
  PGA_CS  <= cs_pga_r;
  POT_CS  <= cs_pot_r;

  busy <= '0' when state = IDLE else '1';

end rtl;

=======
----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 11/23/2026 03:53:52 PM
-- Design Name: 
-- Module Name: SPI_PGA_ATT - Behavioral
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

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;
-- Gain codes
-- 000 = 1
-- 001 = 2
-- 010 = 4
-- 011 = 5
-- 100 = 8
-- 101 = 10
-- 110 = 16
-- 111 = 32
--Atten codes
-- ...

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity SPI_PGA_ATT is
     generic(
     CLK_div : positive := 50                          -- 100 MHz / (2*50) = 1 MHz SCLK
     );
     port (
     clk : in std_logic;
     PGA_CLK : out std_logic;
     PGA_CS : out std_logic;
     PGA_SI : out std_logic;
     POT_CLK : out std_logic;
     POT_CS : out std_logic;
     POT_SI : out std_logic;
     Selected_Gain : in std_logic_vector(2 downto 0);  -- MCP6S91 gain code
     Selected_Atten : in std_logic_vector(7 downto 0); -- AD5260 wiper position
     Gain : in std_logic;                              -- pulse: send Selected_Gain
     atten : in std_logic;                             -- pulse: send Selected_Atten
     busy : out std_logic                              -- '1' while a frame is being sent
     );
end SPI_PGA_ATT;

architecture rtl of SPI_PGA_ATT is

  type state_t is (IDLE, SHIFT, GAP);
  signal state : state_t := IDLE;

  signal tick_cnt : integer range 0 to CLK_div-1 := 0; -- counts 0 to 49 makes 500 ns half period
  signal shreg    : std_logic_vector(15 downto 0) := (others => '0'); -- reg holding the frame (turbs frame into serial bits)
  signal bit_cnt  : integer range 0 to 16 := 0; -- counts how many bits left to serialize
  signal sclk_r   : std_logic := '0'; -- spi clock
  signal cs_pga_r : std_logic := '1'; -- pga chip select
  signal cs_pot_r : std_logic := '1'; -- pot chip select

begin

  process(clk) -- runs when clk changes
  begin
    if rising_edge(clk) then --on positive clock edge
      case state is

        when IDLE => -- waiting for request
          tick_cnt <= 0; -- keep timer
          sclk_r   <= '0'; -- 
          if Gain = '1' then -- req to change gain
            shreg    <= x"40" & "00000" & Selected_Gain; -- write gain instruction + gain byte
            bit_cnt  <= 16; -- pga takes double frame
            cs_pga_r <= '0'; -- chip select on PGA goes low
            state    <= SHIFT; -- change state
          elsif atten = '1' then -- req to change gain 
            shreg    <= Selected_Atten & x"00"; -- 8 bits, placed in the top byte
            bit_cnt  <= 8;  -- POT takes single frame
            cs_pot_r <= '0'; -- chip select low
            state    <= SHIFT; -- change state
          end if;

        when SHIFT => -- sending bits now
          if tick_cnt = CLK_div-1 then  -- every half SCLK period
            tick_cnt <= 0; -- keep timer
            if sclk_r = '0' then -- SCKL is low?
              if bit_cnt = 0 then  -- all bits sent => raise CS
                cs_pga_r <= '1'; --chip select pga high ie frame done
                cs_pot_r <= '1'; --chip select pot high ie frame done
                state    <= GAP; -- change state
              else
                sclk_r <= '1';   -- rising edge chip samples SI
              end if;
            else
              sclk_r  <= '0'; -- falling edge: next bit onto SI
              shreg   <= shreg(14 downto 0) & '0'; --send another bit to SI 
              bit_cnt <= bit_cnt - 1; -- dec bits left 
            end if;
          else
            tick_cnt <= tick_cnt + 1; --keep timer
          end if;

        when GAP =>   -- keep CS high a while before next frame
          if tick_cnt = CLK_div-1 then -- 500 ns passed yet?
            tick_cnt <= 0; -- if yes reset timer 
            state    <= IDLE; -- ready for new request
          else
            tick_cnt <= tick_cnt + 1; -- no inc the timer
          end if;

      end case;
    end if;
  end process;

  -- SCLK and data go to both chips; only the one with CS low listens
  PGA_CLK <= sclk_r;
  POT_CLK <= sclk_r;
  PGA_SI  <= shreg(15);
  POT_SI  <= shreg(15);
  PGA_CS  <= cs_pga_r;
  POT_CS  <= cs_pot_r;

  busy <= '0' when state = IDLE else '1';

end rtl;

>>>>>>> e54482f6f63bdda03ab21caf8f64d642162aeda2:fpga/spi_interface/SPI_PGA_ATT.vhdl
