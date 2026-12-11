library IEEE; use IEEE.STD_LOGIC_1164.ALL; use ieee.numeric_std.all; use work.range_pkg.all;
entity tb_level_converter is end;
architecture s of tb_level_converter is
  signal clk : std_logic := '0'; signal rst : std_logic := '1';
  signal smp : std_logic_vector(11 downto 0) := (others=>'0'); signal sv : std_logic := '0';
  signal rs : range_idx_t := 0; signal so : std_logic_vector(19 downto 0); signal sov, cl : std_logic;
  type t_in is record c : natural; r : range_idx_t; end record;
  type t_arr is array (natural range <>) of t_in;
  constant V : t_arr := ((3654,0),(786,0),(2220,0),(0,0),(4095,0),(4095,2),(0,2),(3000,1));
begin
  clk <= not clk after 5 ns;
  dut: entity work.Level_Converter
    port map (
      clk_100mhz => clk,
      reset => rst,
      sample => smp,
      range_sel => rs,
      sample_valid => sv,
      Sample_out => so,
      Sample_out_valid => sov,
      clip => cl
    );
  process begin
    wait for 20 ns; wait until rising_edge(clk); rst <= '0';
    for i in V'range loop smp <= std_logic_vector(to_unsigned(V(i).c,12)); rs <= V(i).r; sv <= '1'; wait until rising_edge(clk); end loop;
    sv <= '0'; wait for 100 ns; std.env.finish;
  end process;
  process(clk) begin if rising_edge(clk) and sov='1' then
    report "out=" & integer'image(to_integer(signed(so))) & "  V=" & real'image(real(to_integer(signed(so)))/131072.0) & " clip=" & std_logic'image(cl);
  end if; end process;
end;