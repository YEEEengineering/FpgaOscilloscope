library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.numeric_std.all;


entity root is
    Port ( CLK100MHZ : in STD_LOGIC;
           CPU_RESETN : in STD_LOGIC;
           UART_TX_OUT : out STD_LOGIC;
           BTNL : in STD_LOGIC;
           BTNR : in STD_LOGIC
           );
end root;

architecture rtl of root is
signal data : std_logic_vector(7 downto 0);
signal ready : std_logic;
signal valid : std_logic;
constant message1 : string := "Hello from group 2!";
constant message2 : string := "We are the best!   ";

    begin
    uart_tx_inst : entity work.uart_tx
    port map (
        data => data,
        valid => valid,
        clk => CLK100MHZ,
        reset_n => CPU_RESETN,
        tx => UART_TX_OUT,
        ready => ready
    );
    
    process(CLK100MHZ, CPU_RESETN)
    variable index : integer range 1 to 19;
    variable current_message : string(1 to 19);
    
    begin
        if rising_edge(CLK100MHZ) then
            if BTNL = '1' then
                current_message := message1;
            elsif BTNR = '1' then
                current_message := message2;
            else
   
                if valid = '1' and ready = '1' then 
                    valid <= '0';
                end if;
            
                if ready = '1' and valid = '0' then
                    data <= std_logic_vector(to_unsigned(character'pos(current_message(index)), 8));
                    valid <= '1';
                    if index = 19 then
                        index := 1;
                    else
                        index := index + 1;
                    end if;
                end if;
            end if;
        end if;
        
        if CPU_RESETN = '0' then
            index := 1;
            data <= (OTHERS => '0');
        end if;
    end process;   
end rtl;
    