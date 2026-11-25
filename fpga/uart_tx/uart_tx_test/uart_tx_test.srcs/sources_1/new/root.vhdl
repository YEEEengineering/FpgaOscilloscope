library IEEE;
use IEEE.STD_LOGIC_1164.ALL;


entity root is
    Port ( CLK100MHZ : in STD_LOGIC;
           CPU_RESETN : in STD_LOGIC;
           JA_UART : out STD_LOGIC
           );
end root;

architecture rtl of root is
    begin
    wrapper_inst : entity work.uart_tx
    port map (
        data => "01010101",
        valid => '1',
        clk => CLK100MHZ,
        reset_n => CPU_RESETN,
        tx => JA_UART
    );
   
end rtl;
    