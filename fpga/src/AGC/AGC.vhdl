-- Engineer: Niclas Collard

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use ieee.numeric_std.all;
use work.range_pkg.all;

entity AGC is
    generic (
        WINDOW_LEN    : positive := 65536;  -- samples per window (65 ms at 1 MSPS)
        SETTLE_CYCLES : positive := 10000;  -- 100 us at 100 MHz
        UP_WINDOWS    : positive := 4       -- quiet windows in a row before stepping up
    );
    port (
        clk_100mhz   : in  std_logic;
        reset        : in  std_logic;  -- synchronous, active high
        -- From the XADC
        sample       : in  std_logic_vector(11 downto 0);
        sample_valid : in  std_logic;
        -- To the Level Converter
        sample_val_out : out std_logic;
        range_sel    : out range_idx_t;
        error        : out std_logic;  -- clipping in the least sensitive range
        -- To/from SPI_Interface
        Selected_Gain  : out std_logic_vector(2 downto 0);  -- PGA code for range_sel
        Selected_Atten : out std_logic_vector(7 downto 0);  -- pot code for range_sel
        Gain : out std_logic;  -- 1-cycle pulse: send Selected_Gain
        atten : out std_logic; -- 1-cycle pulse: send Selected_Atten
        busy : in std_logic    -- '1' while a frame is being sent
    );
end entity AGC;

architecture rtl of AGC is
    type state_t is (send_gain, gain_start, gain_done,
                     send_atten, atten_start, atten_done,
                     waiting, ready);
    signal   settle_cnt    : natural range 0 to SETTLE_CYCLES - 1 := 0;
    -- Start-up: begin by writing the least sensitive range to the chips
    signal state : state_t := send_gain;  -- the starting state
    signal range_sel_r : range_idx_t := N_RANGES - 1;  -- least sensitive range
    signal error_r     : std_logic := '0';
    signal gain_r      : std_logic := '0';
    signal atten_r     : std_logic := '0';
    constant margin    : natural := 16;
    -- Step-up (more sensitive) detection
    signal win_cnt   : natural range 0 to WINDOW_LEN - 1 := 0;      -- samples in this window
    signal win_max   : unsigned(11 downto 0) := (others => '0');     -- largest sample in window
    signal win_min   : unsigned(11 downto 0) := (others => '1');     -- smallest sample in window
    signal quiet_cnt : natural range 0 to UP_WINDOWS - 1 := 0;      -- small windows in a row
    signal clipped   : std_logic := '0';                             -- any clipping this window

    -- Limits for stepping from range i to the more sensitive i-1 (raw ADC codes,
    -- range i). Signal must stay inside (UP_LO, UP_HI) for the whole window.
    -- Calculated from RANGE_TABLE with 85 % of the next range's headroom.
    -- Recalculate if the LUT changes.
    type thresh_t is array (range_idx_t) of natural;
    --                              0     1     2     3     4     5     6     7
    constant UP_HI : thresh_t := (4095, 3626, 3629, 3617, 3654, 3638, 3627, 3590, 3625, 3631, 3619, 3627, 3629, 3621);
    constant UP_LO : thresh_t := (   0,  564,  542,  535,  553,  545,  451,  540, 526,  520,  532,  524,  522,  531);


begin
    process (clk_100mhz)
        variable s  : unsigned(11 downto 0);
        variable mx : unsigned(11 downto 0);
        variable mn : unsigned(11 downto 0);
    begin
        if rising_edge(clk_100mhz) then
            gain_r  <= '0';   -- request pulses: '0' unless a state sets them
            atten_r <= '0';   -- request pulses: '0' unless a state sets them

            if reset = '1' then
                -- Same as power-up least sensitive range write it to the chips
                range_sel_r <= N_RANGES - 1;
                error_r     <= '0';
                quiet_cnt   <= 0;
                state       <= send_gain;
            else
                case state is
                    -- PGA request. wait for SPI to start... wait for SPI to finish
                    when send_gain =>
                        if busy = '0' then           -- SPI idle. send the request
                            gain_r <= '1';
                            state  <= gain_start;
                        end if;

                    when gain_start =>
                        if busy = '1' then           -- SPI has taken the request.
                            state <= gain_done;
                        end if;

                    when gain_done =>
                        if busy = '0' then           -- PGA frame sent
                            state <= send_atten;
                        end if;

                    -- Pot: same three steps
                    when send_atten =>
                        atten_r <= '1';              -- SPI is idle
                        state   <= atten_start;

                    when atten_start =>
                        if busy = '1' then
                            state <= atten_done;
                        end if;

                    when atten_done =>
                        if busy = '0' then           -- pot frame sent
                            settle_cnt <= 0;
                            state      <= waiting;
                        end if;

                    when waiting =>
                        if settle_cnt = SETTLE_CYCLES - 1 then
                            state   <= ready;          -- 100 us have passed
                            -- start a clean window in the new range
                            win_cnt <= 0;
                            win_max <= (others => '0');
                            win_min <= (others => '1');
                            clipped <= '0';
                        else
                            settle_cnt <= settle_cnt + 1;
                        end if;

                    when ready =>
                        if sample_valid = '1' then
                            s := unsigned(sample);

                            -- min/max including this sample
                            mx := win_max;
                            mn := win_min;
                            if s > mx then mx := s; end if;
                            if s < mn then mn := s; end if;

                            if (s >= 4095 - margin) or (s <= margin) then
                                -- Clipping: less sensitive 
                                quiet_cnt <= 0;
                                clipped   <= '1';
                                if range_sel_r < N_RANGES - 1 then
                                    range_sel_r <= range_sel_r + 1;    -- less sensitive
                                    error_r     <= '0';
                                    state       <= send_gain;
                                else
                                    error_r     <= '1';
                                end if;

                            elsif win_cnt = WINDOW_LEN - 1 then
                                if range_sel_r > 0
                                   and mx < UP_HI(range_sel_r)
                                   and mn > UP_LO(range_sel_r) then
                                    if quiet_cnt = UP_WINDOWS - 1 then
                                        range_sel_r <= range_sel_r - 1;  -- more sensitive
                                        quiet_cnt   <= 0;
                                        state       <= send_gain;
                                    else
                                        quiet_cnt <= quiet_cnt + 1;
                                    end if;
                                else
                                    quiet_cnt <= 0;
                                end if;

                                -- a whole window without clipping clear error
                                if clipped = '0' then
                                    error_r <= '0';
                                end if;

                                -- next window
                                win_cnt <= 0;
                                win_max <= (others => '0');
                                win_min <= (others => '1');
                                clipped <= '0';

                            else
                                win_cnt <= win_cnt + 1;
                                win_max <= mx;
                                win_min <= mn;
                            end if;
                        end if;
                end case;
            end if;
        end if;
    end process;

    -- Samples only reach the Level Converter in the ready state
    sample_val_out <= sample_valid when state = ready else '0';
    range_sel      <= range_sel_r;
    error          <= error_r;
    Selected_Gain  <= RANGE_TABLE(range_sel_r).pga_code;
    Selected_Atten <= RANGE_TABLE(range_sel_r).pot_code;
    Gain           <= gain_r;
    atten          <= atten_r;

end architecture rtl;