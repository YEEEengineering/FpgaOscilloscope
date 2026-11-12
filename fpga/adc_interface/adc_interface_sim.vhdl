library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;  

entity tb_adc_interface is
end entity tb_adc_interface;

architecture sim of tb_adc_interface is
    constant CLK_PERIOD : time := 10 ns;  -- 100 MHz clock
    constant TB_TIMEOUT_CYCLES : positive := 8;  -- short timeout for simulation

    -- Testbench signals connected to DUT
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
    -- Create the 100 MHz clock
    clk_100mhz <= not clk_100mhz after CLK_PERIOD / 2;

    -- Instantiate the ADC interface under test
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

    stimulus : process
        -- Wait one clock edge, then an extra 1 ns, so checked values are stable
        procedure tick is
        begin
            wait until rising_edge(clk_100mhz);
            wait for 1 ns;
        end procedure;

        -- Simulate one conversion and the following DRP read cycle
        procedure send_sample(
            constant expected_code : in natural;
            constant hold_eoc_high : in boolean := false
        ) is
        begin
            -- Keep the test data inside a valid 12-bit ADC range
            assert expected_code <= 4095
                report "TEST ERROR: invalid 12-bit test code" severity failure;

            -- Start from idle state
            eoc <= '0';
            drdy <= '0';
            tick;
            assert den = '0' report "Unexpected DEN before EOC" severity failure;

            -- Conversion is done; DUT should request a read from VAUX3
            eoc <= '1';
            tick;
            assert den = '1' report "DEN missing after EOC" severity failure;
            assert reader_busy = '1' report "reader_busy should be high" severity failure;
            assert daddr = "0010011" report "Wrong address; expected VAUX3 = 0x13" severity failure;
            assert dwe = '0' report "DWE must be low for a read" severity failure;
            assert sample_valid = '0' report "sample_valid too early" severity failure;

            if not hold_eoc_high then
                eoc <= '0';
            end if;

            -- Wait for the simulated XADC DRP response
            for i in 1 to 3 loop
                tick;
                assert den = '0' report "DEN must be a one-cycle pulse" severity failure;
                assert sample_valid = '0' report "sample_valid before DRDY" severity failure;
                assert error_timeout = '0' report "Unexpected timeout" severity failure;
            end loop;

            -- Put a valid ADC word on DO[15:4] and set DRDY high
            -- Lower nibble is nonzero to prove the DUT slices correctly
            do   <= std_logic_vector(to_unsigned(expected_code, 12)) & "1010";
            drdy <= '1';
            tick;

            -- The DUT should take only the upper 12 bits and output the sample
            assert sample = std_logic_vector(to_unsigned(expected_code, 12))
                report "Wrong ADC sample. Expected " & integer'image(expected_code)
                    & ", got " & integer'image(to_integer(unsigned(sample)))
                severity failure;
            assert sample_valid = '1'
                report "sample_valid missing when DRDY asserted" severity failure;
            assert den = '0' report "Unexpected DEN during DRDY" severity failure;

            -- sample_valid should be a one-cycle pulse only
            tick;
            assert sample_valid = '0'
                report "sample_valid must be exactly one clock cycle" severity failure;

            -- DRDY drops low; the reader should return to WAIT_EOC
            drdy <= '0';
            tick;
            assert reader_busy = '0'
                report "Reader did not return to WAIT_EOC" severity failure;
            assert sample_valid = '0' report "Unexpected extra sample" severity failure;

            if hold_eoc_high then
                -- A held-high EOC should not start a second read
                tick;
                assert den = '0'
                    report "Duplicate DEN while EOC remains high" severity failure;
                eoc <= '0';
                tick;
            end if;

            assert error_timeout = '0' report "Unexpected error" severity failure;
            report "PASS: received ADC code " & integer'image(expected_code) severity note;
        end procedure;
    begin
        -- Test 1: reset state and constant DRP address / read mode
        tick;
        assert sample = std_logic_vector(to_unsigned(0, 12))
            report "Sample must reset to zero" severity failure;
        assert sample_valid = '0' report "sample_valid high after reset" severity failure;
        assert den = '0' report "DEN high after reset" severity failure;
        assert reader_busy = '0' report "Busy after reset" severity failure;
        assert error_timeout = '0' report "Error high after reset" severity failure;
        assert daddr = "0010011" and dwe = '0'
            report "DRP address or read mode incorrect" severity failure;

        -- Release reset and start normal operation
        reset <= '0';
        tick;

        -- Test 2: normal reads corresponding to XADC input 0.1, 0.5, 0.9 V.
        send_sample(410);
        send_sample(2048);  
        send_sample(3686, true); -- keep EOC high to test duplicate trigger prevention

        -- Test 3: no DRDY response => sticky timeout and FAULT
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

        -- In FAULT, a new EOC must not start another read
        eoc <= '1';
        tick;
        assert den = '0' report "Reader did not stay in FAULT" severity failure;

        -- Test 4: reset must recover from FAULT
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

        -- Test 5: DRDY stuck high AFTER a valid read => timeout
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

        -- All checks passed; stop the simulation
        report "ALL ADC INTERFACE TESTS PASSED" severity note;
        finish;
        wait;
    end process;
end architecture sim;
