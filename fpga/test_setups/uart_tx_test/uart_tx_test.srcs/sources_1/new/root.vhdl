library IEEE;
use IEEE.STD_LOGIC_1164.ALL;


entity root is
    Port ( CLK100MHZ : in STD_LOGIC;
           CPU_RESETN : in STD_LOGIC;
           UART_RXD_OUT : out STD_LOGIC);
end root;

architecture rtl of root is
    signal tx : STD_LOGIC;
    signal ready : STD_LOGIC
    
    wrapper_inst : entity work.uart_tx
    port map (
        data => UART_RXD_OUT;
        valid => '1';
        clk => CLK100MHZ;
        reset_n => CPU_RESETN;
        tx => UART_RXD_OUT;
        ready => ready
    );
begin
    data <= "10101010";
    valid <= '1';
end rtl;
