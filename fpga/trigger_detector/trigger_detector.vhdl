library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity trigger_detector is
    port (
        clk              : in  std_logic;
        reset            : in  std_logic;
        c_sample         : in  std_logic_vector(19 downto 0);
        c_sample_valid   : in  std_logic;
        trigger_level    : in  std_logic_vector(19 downto 0);
        trigger_mode     : in  std_logic; -- 0 = rising, 1 = falling
        force            : in  std_logic;
        trigger_detected : out std_logic
    );
end entity;

architecture rtl of trigger_detector is
    signal previous_sample : signed(19 downto 0) := (others => '0');
    signal have_previous   : std_logic := '0';
    signal force_previous  : std_logic := '0';
    signal trigger_reg     : std_logic := '0';
begin
    trigger_detected <= trigger_reg;

    process(clk)
        variable current_value : signed(19 downto 0);
        variable level_value   : signed(19 downto 0);
    begin
        if rising_edge(clk) then
            trigger_reg <= '0';

            if reset = '1' then
                previous_sample <= (others => '0');
                have_previous   <= '0';
                force_previous  <= '0';
                trigger_reg     <= '0';
            else
                current_value := signed(c_sample);
                level_value   := signed(trigger_level);

                -- One event per low-to-high transition on force.
                if force = '1' and force_previous = '0' then
                    trigger_reg <= '1';

                elsif c_sample_valid = '1' then
                    if have_previous = '1' then
                        if trigger_mode = '0' then
                            -- Rising: below threshold -> at/above threshold
                            if previous_sample < level_value and
                               current_value >= level_value then
                                trigger_reg <= '1';
                            end if;
                        else
                            -- Falling: above threshold -> at/below threshold
                            if previous_sample > level_value and
                               current_value <= level_value then
                                trigger_reg <= '1';
                            end if;
                        end if;
                    end if;

                    previous_sample <= current_value;
                    have_previous   <= '1';
                end if;

                force_previous <= force;
            end if;
        end if;
    end process;
end architecture;