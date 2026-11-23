-- Import standard VHDL types and helpers used by this testbench.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;  -- Provides finish, which stops the simulation.

-- A testbench has no external pins; it creates and checks signals internally.
entity tb_adc_interface is
end entity tb_adc_interface;

architecture sim of tb_adc_interface is
    -- One clock period is 10 ns, which represents a 100 MHz clock.
    constant CLK_PERIOD : time := 10 ns;
    -- Use a short timeout so timeout tests finish quickly in simulation.
    constant TB_TIMEOUT_CYCLES : positive := 8;

    -- DUT means "Design Under Test": the adc_interface being tested.
    -- These signals act like the connections to a simulated XADC.
    signal clk_100mhz : std_logic := '0';
    signal reset      : std_logic := '1';
    signal eoc        : std_logic := '0';
    signal drdy       : std_logic := '0';
    signal do         : std_logic_vector(15 downto 0) := (others => '0');
    signal den        : std_logic;
    signal daddr      : std_logic_vector(6 downto 0);
    signal dwe        : std_logic;
    signal sample     : std_logic_vector(11 downto 0);
    signal sample_valid  : std_logic;
    signal reader_busy   : std_logic;
    signal error_timeout : std_logic;
begin
    -- Toggle the clock every half period to create a continuous clock.
    clk_100mhz <= not clk_100mhz after CLK_PERIOD / 2;

    -- Create the DUT instance and set its timeout to 8 clock cycles.
    -- generic map sets configuration values; port map connects signals.
    dut : entity work.adc_interface
        generic map (TIMEOUT_CYCLES => TB_TIMEOUT_CYCLES)
        port map (
            clk_100mhz    => clk_100mhz,
            reset         => reset,
            eoc           => eoc,
            drdy          => drdy,
            do            => do,
            den           => den,
            daddr         => daddr,
            dwe           => dwe,
            sample        => sample,
            sample_valid  => sample_valid,
            reader_busy   => reader_busy,
            error_timeout => error_timeout
        );

    -- This process applies test inputs and checks the DUT outputs.
    stimulus : process
        -- Wait for a rising clock edge, then allow registered outputs to update.
        procedure tick is
        begin
            wait until rising_edge(clk_100mhz);
            wait for 1 ns;
        end procedure;

        -- Simulate one complete ADC conversion and check its result.
        procedure send_sample(
            constant expected_code : in natural;
            constant hold_eoc_high : in boolean := false
        ) is
        begin
            -- A 12-bit unsigned value can range from 0 to 4095.
            assert expected_code <= 4095
                report "TEST ERROR: invalid 12-bit test code" severity failure;

            -- Start with EOC and DRDY low, as when the interface is idle.
            eoc <= '0';
            drdy <= '0';
            tick;
            -- DEN should not be requested before a conversion completes.
            assert den = '0' report "Unexpected DEN before EOC" severity failure;

            -- Raise EOC to tell the DUT that a conversion has completed.
            -- The DUT should respond with a one-cycle DRP read request on DEN.
            eoc <= '1';
            tick;
            assert den = '1' report "DEN missing after EOC" severity failure;
            assert reader_busy = '1' report "reader_busy should be high" severity failure;
            assert daddr = "0010011" report "Wrong address; expected VAUX3 = 0x13" severity failure;
            assert dwe = '0' report "DWE must be low for a read" severity failure;
            assert sample_valid = '0' report "sample_valid too early" severity failure;

            -- Normally EOC is a pulse; one test keeps it high to check edge detection.
            if not hold_eoc_high then
                eoc <= '0';
            end if;

            -- Delay the simulated XADC response by three clock cycles.
            for i in 1 to 3 loop
                tick;
                assert den = '0' report "DEN must be a one-cycle pulse" severity failure;
                assert sample_valid = '0' report "sample_valid before DRDY" severity failure;
                assert error_timeout = '0' report "Unexpected timeout" severity failure;
            end loop;

            -- Put the 12-bit test code in DO[15:4], where the DUT expects it.
            -- The low four bits are nonzero to catch an incorrect bit selection.
            do   <= std_logic_vector(to_unsigned(expected_code, 12)) & "1010";
            drdy <= '1';
            tick;

            -- Check that the DUT outputs exactly the expected 12-bit code.
            assert sample = std_logic_vector(to_unsigned(expected_code, 12))
                report "Wrong ADC sample. Expected " & integer'image(expected_code)
                    & ", got " & integer'image(to_integer(unsigned(sample)))
                severity failure;
            assert sample_valid = '1'
                report "sample_valid missing when DRDY asserted" severity failure;
            assert den = '0' report "Unexpected DEN during DRDY" severity failure;

            -- Keep DRDY high another cycle; sample_valid must not repeat.
            tick;
            assert sample_valid = '0'
                report "sample_valid must be exactly one clock cycle" severity failure;

            -- Lower DRDY; the DUT should finish this read and become idle.
            drdy <= '0';
            tick;
            assert reader_busy = '0'
                report "Reader did not return to WAIT_EOC" severity failure;
            assert sample_valid = '0' report "Unexpected extra sample" severity failure;

            if hold_eoc_high then
                -- A high EOC level must not cause another request without a new edge.
                tick;
                assert den = '0'
                    report "Duplicate DEN while EOC remains high" severity failure;
                eoc <= '0';
                tick;
            end if;

            assert error_timeout = '0' report "Unexpected error" severity failure;
            -- Print a message so each successful normal read is visible in the log.
            report "PASS: received ADC code " & integer'image(expected_code) severity note;
        end procedure;
    begin
        -- Test 1: check reset values and the fixed VAUX3 read address.
        tick;
        assert sample = std_logic_vector(to_unsigned(0, 12))
            report "Sample must reset to zero" severity failure;
        assert sample_valid = '0' report "sample_valid high after reset" severity failure;
        assert den = '0' report "DEN high after reset" severity failure;
        assert reader_busy = '0' report "Busy after reset" severity failure;
        assert error_timeout = '0' report "Error high after reset" severity failure;
        assert daddr = "0010011" and dwe = '0'
            report "DRP address or read mode incorrect" severity failure;

        -- Deassert reset so the DUT can begin accepting conversions.
        reset <= '0';
        tick;

        -- Test 2: read low, middle, and high 12-bit values.
        -- The third call holds EOC high to check that one level causes one read.
        send_sample(410);
        send_sample(2048);  
        send_sample(3686, true); -- keep EOC high to test duplicate trigger prevention

        -- Test 3: never assert DRDY; the DUT should time out and enter FAULT.
        eoc <= '0';
        drdy <= '0';
        tick;
        eoc <= '1';
        tick;
        assert den = '1' report "Timeout test: DEN missing" severity failure;
        eoc <= '0';
        for i in 1 to TB_TIMEOUT_CYCLES + 2 loop
            tick;
        end loop;
        assert error_timeout = '1'
            report "Missing timeout when DRDY never arrives" severity failure;
        assert reader_busy = '0' report "Not in FAULT after timeout" severity failure;
        assert sample_valid = '0' report "Invalid sample on timeout" severity failure;

        -- Check that a new EOC is ignored while the DUT is in FAULT.
        eoc <= '1';
        tick;
        assert den = '0' report "Reader did not stay in FAULT" severity failure;

        -- Test 4: reset should clear the error and recover from FAULT.
        eoc <= '0';
        reset <= '1';
        tick;
        assert error_timeout = '0' and reader_busy = '0'
            report "Reset did not clear FAULT" severity failure;
        assert sample = std_logic_vector(to_unsigned(0, 12))
            report "Reset did not clear sample" severity failure;
        reset <= '0';
        tick;
        send_sample(1234);

        -- Test 5: provide one sample, then keep DRDY high until timeout.
        eoc <= '0';
        drdy <= '0';
        tick;
        eoc <= '1';
        tick;
        assert den = '1' report "Stuck-DRDY test: DEN missing" severity failure;
        eoc <= '0';
        tick;
        do   <= std_logic_vector(to_unsigned(2048, 12)) & "1010";
        drdy <= '1';
        tick;
        assert sample_valid = '1' report "Stuck-DRDY: initial read failed" severity failure;
        for i in 1 to TB_TIMEOUT_CYCLES + 2 loop
            tick;
        end loop;
        assert error_timeout = '1'
            report "Missing timeout when DRDY is stuck high" severity failure;
        assert sample_valid = '0' report "Duplicate sample with stuck DRDY" severity failure;

        -- Reaching this line means every assertion passed; end the simulation.
        report "ALL ADC INTERFACE TESTS PASSED" severity note;
        finish;
        wait;
    end process;
end architecture sim;
