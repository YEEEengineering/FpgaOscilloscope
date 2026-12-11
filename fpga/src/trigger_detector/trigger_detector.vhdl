library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity trigger_detector is
    port (
        clk               : in  std_logic;
        reset             : in  std_logic;

        -- From Level Converter
        c_sample          : in  signed(19 downto 0);
        c_sample_valid    : in  std_logic;

        -- From Config Registers
        trigger_level     : in  signed(19 downto 0);
        trigger_mode      : in  std_logic;
        force_trigger             : in  std_logic;
        trigger_enabled : in std_logic;

        -- To Capture FSM
        d_sample          : out signed(19 downto 0);
        d_sample_valid    : out std_logic;
        trigger_detected  : out std_logic
    );
end entity trigger_detector;

architecture rtl of trigger_detector is

    signal previous_sample : signed(19 downto 0) := (others => '0');
    signal have_previous   : std_logic := '0';
    signal force_previous  : std_logic := '0';
    signal trigger_pulse   : std_logic := '0';

begin
    -- Trigger notification.
    trigger_detected <= trigger_pulse;

    process(clk, reset)

        variable force_rising_edge : boolean;
        variable threshold_crossed : boolean;

    begin

        if reset = '1' then
                previous_sample <= (others => '0');
                have_previous   <= '0';
                force_previous  <= '0';
                trigger_pulse   <= '0';
                d_sample_valid <= '0';
                
        elsif rising_edge(clk) then
            d_sample_valid <= c_sample_valid;
            d_sample <= c_sample;

            -- Default: no trigger pulse.
            trigger_pulse <= '0';

                -- Detect rising edge of force.
                force_rising_edge :=
                    (force_trigger = '1' and force_previous = '0');

                force_previous <= force_trigger;

                -- Check threshold crossings only for valid samples.
                threshold_crossed := false;

                if c_sample_valid = '1' then

                    if have_previous = '1' then

                        if trigger_mode = '0' then

                            if previous_sample < trigger_level and
                               c_sample >= trigger_level then

                                threshold_crossed := true;

                            end if;

                        else

                            if previous_sample > trigger_level and
                               c_sample <= trigger_level then

                                threshold_crossed := true;

                            end if;

                        end if;

                    end if;

                    -- Store latest valid sample.
                    previous_sample <= c_sample;
                    have_previous   <= '1';

                end if;

                -- Trigger on either threshold crossing or force request.
                if force_rising_edge or threshold_crossed then
                    trigger_pulse <= '1';
                end if;

            end if;
    end process;

end architecture rtl;