library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity adc_interface is
    generic (
        TIMEOUT_CYCLES : positive := 64
    );
    port (
        clk_100mhz : in  std_logic; -- 100 MHz clock.
        reset      : in std_logic; -- Synchronous reset; active high.

        -- From XADC Wizard IP.
        eoc     : in  std_logic; -- End of Conversion: high when the XADC completes a measurement.
        drdy    : in std_logic; -- Data Ready: high when valid data is available on the DO bus.
        do      : in std_logic_vector(15 downto 0); -- Data Out: XADC measurement; valid when DRDY is high.

        -- To XADC Wizard IP.
        den     : out std_logic; -- Data Enable: high requests a register transfer.
        daddr   : out std_logic_vector(6 downto 0); -- Address of the XADC register to access.
        dwe     : out std_logic; -- Data Write Enable: high writes to the register; low reads.

        -- Outputs of the ADC interface.
        sample       : out std_logic_vector(11 downto 0); -- The 12-bit ADC sample value.
        sample_valid : out std_logic; -- High when the sample output is valid.

        -- Diagnostics for verification and debugging.
        reader_busy  : out std_logic; -- High when the ADC interface is busy reading a sample.
        error_timeout : out std_logic -- High when a timeout occurs waiting for DRDY.
    );
end entity adc_interface;
    -- r means registered, i.e. a signal that is updated on the rising edge of clk_100mhz.

architecture rtl of adc_interface is
    type state_type is (wait_eoc, wait_drdy, wait_drdy_low, fault);
    signal state         : state_type := wait_eoc;
    signal eoc_previous  : std_logic := '0';
    signal den_r         : std_logic := '0';
    signal sample_r      : std_logic_vector(11 downto 0) := (others => '0');
    signal valid_r       : std_logic := '0';
    signal error_r       : std_logic := '0';
    signal timeout_count : natural range 0 to TIMEOUT_CYCLES - 1 := 0;
begin
    -- XADC register adress for VAUX3 resigter (0x13)
    daddr <= "0010011";
    dwe   <= '0'; -- Read-only access to the register.
    den   <= den_r;

    sample       <= sample_r;
    sample_valid <= valid_r;
    error_timeout <= error_r;
    reader_busy  <= '1' when (state = wait_drdy or state = wait_drdy_low)
                     else '0';
    
    process (clk_100mhz)
    begin
        if rising_edge(clk_100mhz) then
            
            den_r   <= '0';
            valid_r <= '0';

            if reset = '1' then -- Reset all state and outputs.
                state         <= wait_eoc;
                eoc_previous  <= '0';
                den_r         <= '0';
                valid_r       <= '0';
                sample_r      <= (others => '0');
                error_r       <= '0';
                timeout_count <= 0;
            else
                eoc_previous <= eoc;

                case state is
                    when wait_eoc => -- conversion is done, wait for the end of conversion signal to go high.
                        if eoc = '1' and eoc_previous = '0' then -- -- Request DRP read
                            den_r         <= '1';
                            timeout_count <= 0;
                            state         <= wait_drdy;
                        end if;

                    when wait_drdy =>
                        if drdy = '1' then
                            -- save sample, Upper twelve bits contain the ADC result.
                            sample_r <= do(15 downto 4);
                            valid_r       <= '1';
                            timeout_count <= 0;
                            state         <= wait_drdy_low;
                        elsif timeout_count = TIMEOUT_CYCLES - 1 then
                            -- drdy timeout
                            error_r <= '1';
                            state   <= fault;
                        else
                            -- waiting for drdy to go high, increment timeout counter
                            timeout_count <= timeout_count + 1;
                        end if;

                    when wait_drdy_low =>
                        -- wait for drdy to go low before accepting the next sample. requirement for the XADC protocol.
                        if drdy = '0' then
                            -- next sample can be accepted, go back to wait for the next conversion to complete.
                            state         <= wait_eoc;
                            timeout_count <= 0;
                        elsif timeout_count = TIMEOUT_CYCLES - 1 then
                            -- drdy stuck high
                            error_r <= '1';
                            state   <= fault;
                        else
                            timeout_count <= timeout_count + 1;
                        end if;

                    when fault =>
                        -- Do not accept further samples until reset.
                        null;
                end case;
            end if;
        end if;
    end process;
end architecture rtl;


