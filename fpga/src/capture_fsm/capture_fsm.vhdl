library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity capture_fsm is
    generic (
        ADDR_BITS : positive := 10
    );
    port (
        clk_100mhz : in std_logic;
        reset      : in std_logic;

        -- From Trigger Detector
        d_sample       : in std_logic_vector(19 downto 0);
        d_sample_valid : in std_logic;
        trigger_detected : in std_logic;

        -- Active-high one-clock control pulses
        restart : in std_logic;
        force_trigger : in std_logic;

        -- From Dumping Machine
        dump_done : in std_logic;

        -- To RAM write port
        data_in      : out std_logic_vector(19 downto 0);
        address_in   : out std_logic_vector(ADDR_BITS - 1 downto 0);
        write_enable : out std_logic;

        -- To Dumping Machine
        first_capture_address : out std_logic_vector(ADDR_BITS - 1 downto 0);
        trigger_address       : out std_logic_vector(ADDR_BITS - 1 downto 0);
        end_capture_address   : out std_logic_vector(ADDR_BITS - 1 downto 0);

        -- High while a complete capture is ready to be read
        capture_done : out std_logic
    );
end entity capture_fsm;

architecture rtl of capture_fsm is
    -- The RAM has 2^ADDR_BITS locations; use half before and half from trigger onward.
    constant RAM_DEPTH   : positive := 2 ** ADDR_BITS;
    constant HALF_SAMPLES : positive := RAM_DEPTH / 2;

    -- Capture stages: collect initial history, wait for trigger, collect tail, hold result.
    type state_type is (
        COLLECT_PRE_TRIGGER,
        WAIT_FOR_TRIGGER,
        COLLECT_POST_TRIGGER,
        WAIT_FOR_DUMP
    );
    signal state : state_type := COLLECT_PRE_TRIGGER;

    -- Points to the RAM address used for the next accepted sample.
    signal write_ptr : unsigned(ADDR_BITS - 1 downto 0) := (others => '0');

    -- Counts samples written before and after the trigger.
    signal pre_count  : natural range 0 to HALF_SAMPLES := 0;
    signal post_count : natural range 0 to HALF_SAMPLES := 0;

    -- Remembers a force request until the next valid sample can be written.
    signal force_pending : std_logic := '0';

    -- Store capture addresses so they remain stable while data is dumped.
    signal first_address_r   : unsigned(ADDR_BITS - 1 downto 0) := (others => '0');
    signal trigger_address_r : unsigned(ADDR_BITS - 1 downto 0) := (others => '0');
    signal end_address_r     : unsigned(ADDR_BITS - 1 downto 0) := (others => '0');
begin
    -- Forward the sample to the RAM data input.
    data_in <= d_sample;

    -- The current pointer is the address written when write_enable is high.
    address_in <= std_logic_vector(write_ptr);

    -- Write every valid sample during capture, except when reset/restarting/holding.
    write_enable <= '1' when
        d_sample_valid = '1' and
        reset = '0' and
        restart = '0' and
        (state = COLLECT_PRE_TRIGGER or state = WAIT_FOR_TRIGGER or state = COLLECT_POST_TRIGGER)
        else '0';

    -- Give the dump logic the saved start, trigger, and end addresses.
    first_capture_address <= std_logic_vector(first_address_r);
    trigger_address       <= std_logic_vector(trigger_address_r);
    end_capture_address   <= std_logic_vector(end_address_r);

    -- Keep capture_done high until the dump logic reports completion.
    capture_done <= '1' when state = WAIT_FOR_DUMP else '0';

    capture_process : process(clk_100mhz)
    begin
        if rising_edge(clk_100mhz) then
            if reset = '1' or restart = '1' then
                -- Begin a fresh capture and clear all saved information.
                state             <= COLLECT_PRE_TRIGGER;
                write_ptr         <= (others => '0');
                pre_count         <= 0;
                post_count        <= 0;
                force_pending     <= '0';
                first_address_r   <= (others => '0');
                trigger_address_r <= (others => '0');
                end_address_r     <= (others => '0');
            else
                -- Save a force request if it arrives between valid samples.
                if (state = COLLECT_PRE_TRIGGER or state = WAIT_FOR_TRIGGER) and force_trigger = '1' then
                    force_pending <= '1';
                end if;

                case state is

                    when COLLECT_PRE_TRIGGER =>
                        -- Write enough history samples before waiting for a trigger.
                        if d_sample_valid = '1' then
                            write_ptr <= write_ptr + 1;

                            if pre_count = HALF_SAMPLES - 1 then
                                pre_count <= HALF_SAMPLES;
                                state     <= WAIT_FOR_TRIGGER;
                            else
                                pre_count <= pre_count + 1;
                            end if;
                        end if;

                    when WAIT_FOR_TRIGGER =>
                        -- Keep only the latest 512 samples in the circular RAM buffer.
                        if d_sample_valid = '1' then
                            write_ptr <= write_ptr + 1;

                            if trigger_detected = '1' or
                               force_trigger = '1' or
                               force_pending = '1' then
                                -- This sample is written at write_ptr and is the trigger sample.
                                trigger_address_r <= write_ptr;
                                first_address_r <= write_ptr - to_unsigned(HALF_SAMPLES, ADDR_BITS);
                                end_address_r <= write_ptr + to_unsigned(HALF_SAMPLES - 1, ADDR_BITS);

                                -- Trigger sample is sample 1 of the post-trigger half.
                                post_count    <= 1;
                                force_pending <= '0';

                                if HALF_SAMPLES = 1 then
                                    state <= WAIT_FOR_DUMP;
                                else
                                    state <= COLLECT_POST_TRIGGER;
                                end if;
                            end if;
                        end if;

                    when COLLECT_POST_TRIGGER =>
                        -- Write the remaining samples after the trigger sample.
                        if d_sample_valid = '1' then
                            write_ptr <= write_ptr + 1;

                            if post_count = HALF_SAMPLES - 1 then
                                post_count <= HALF_SAMPLES;
                                state      <= WAIT_FOR_DUMP;
                            else
                                post_count <= post_count + 1;
                            end if;
                        end if;

                    when WAIT_FOR_DUMP =>
                        -- Keep the completed capture unchanged until dumping finishes.
                        if dump_done = '1' then
                            state             <= COLLECT_PRE_TRIGGER;
                            write_ptr         <= (others => '0');
                            pre_count         <= 0;
                            post_count        <= 0;
                            force_pending     <= '0';
                            first_address_r   <= (others => '0');
                            trigger_address_r <= (others => '0');
                            end_address_r     <= (others => '0');
                        end if;

                end case;
            end if;
        end if;
    end process capture_process;

end architecture rtl;

