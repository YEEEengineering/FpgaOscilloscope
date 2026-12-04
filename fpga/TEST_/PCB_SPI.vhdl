library ieee;
use ieee.std_logic_1164.all;

-- Debug subsystem for testing the ADC reader and the PGA / digital potentiometer.
-- Connect the xadc_* ports to an XADC Wizard configured for VAUX3.
entity PCB_SPI is
	generic (
		-- 100 MHz clock * 10 ms button debounce time.
		DEBOUNCE_CYCLES : positive := 1_000_000
	);
	port (
		clk_100mhz : in std_logic;
		reset      : in std_logic; -- Active-high reset.

		-- Board buttons start one SPI command each.
		btn_gain  : in std_logic;
		btn_atten : in std_logic;

		-- Nexys A7 slide switches select the values sent to the PCB.
		-- SW[2:0] selects gain; SW[10:3] selects attenuation.
		sw : in std_logic_vector(15 downto 0);

		-- Connect these ports to the XADC Wizard DRP interface.
		xadc_eoc_i   : in  std_logic;
		xadc_drdy_i  : in  std_logic;
		xadc_do_i    : in  std_logic_vector(15 downto 0);
		xadc_den_o   : out std_logic;
		xadc_daddr_o : out std_logic_vector(6 downto 0);
		xadc_dwe_o   : out std_logic;

		-- Connect these pins to the external PCB signals.
		PGA_CLK : out std_logic;
		PGA_CS  : out std_logic;
		PGA_SI  : out std_logic;
		POT_CLK : out std_logic;
		POT_CS  : out std_logic;
		POT_SI  : out std_logic;

		-- LEDs show the latest ADC sample and useful status flags.
		led : out std_logic_vector(15 downto 0)
	);
end entity PCB_SPI;

architecture rtl of PCB_SPI is
	signal gain_sync_1  : std_logic := '0';
	signal gain_sync_2  : std_logic := '0';
	signal atten_sync_1 : std_logic := '0';
	signal atten_sync_2 : std_logic := '0';

	signal gain_button  : std_logic := '0';
	signal atten_button : std_logic := '0';
	signal gain_count   : natural range 0 to DEBOUNCE_CYCLES - 1 := 0;
	signal atten_count  : natural range 0 to DEBOUNCE_CYCLES - 1 := 0;
	signal gain_pulse   : std_logic := '0';
	signal atten_pulse  : std_logic := '0';

	signal adc_sample       : std_logic_vector(11 downto 0);
	signal adc_sample_valid : std_logic;
	signal adc_reader_busy  : std_logic;
	signal adc_error        : std_logic;
	signal spi_busy         : std_logic;
	signal sample_seen      : std_logic := '0';
begin
	-- Synchronize and debounce the physical push buttons.
	-- Each button creates one one-clock pulse when pressed.
	button_process : process (clk_100mhz)
	begin
		if rising_edge(clk_100mhz) then
			gain_sync_1  <= btn_gain;
			gain_sync_2  <= gain_sync_1;
			atten_sync_1 <= btn_atten;
			atten_sync_2 <= atten_sync_1;

			gain_pulse  <= '0';
			atten_pulse <= '0';

			if reset = '1' then
				gain_button  <= '0';
				atten_button <= '0';
				gain_count   <= 0;
				atten_count  <= 0;
				gain_sync_1  <= '0';
				gain_sync_2  <= '0';
				atten_sync_1 <= '0';
				atten_sync_2 <= '0';
			else
				-- Accept a new gain-button state only after it stays stable.
				if gain_sync_2 = gain_button then
					gain_count <= 0;
				elsif gain_count = DEBOUNCE_CYCLES - 1 then
					gain_count  <= 0;
					gain_button <= gain_sync_2;
					if gain_sync_2 = '1' then
						gain_pulse <= '1';
					end if;
				else
					gain_count <= gain_count + 1;
				end if;

				-- Accept a new attenuation-button state only after it stays stable.
				if atten_sync_2 = atten_button then
					atten_count <= 0;
				elsif atten_count = DEBOUNCE_CYCLES - 1 then
					atten_count  <= 0;
					atten_button <= atten_sync_2;
					if atten_sync_2 = '1' then
						atten_pulse <= '1';
					end if;
				else
					atten_count <= atten_count + 1;
				end if;
			end if;
		end if;
	end process button_process;

	-- Read samples from the XADC Wizard. The Wizard owns the analog pins;
	-- this module connects only to its digital DRP signals.
	adc_reader : entity work.adc_interface
		port map (
			clk_100mhz  => clk_100mhz,
			reset       => reset,
			eoc         => xadc_eoc_i,
			drdy        => xadc_drdy_i,
			do          => xadc_do_i,
			den         => xadc_den_o,
			daddr       => xadc_daddr_o,
			dwe         => xadc_dwe_o,
			sample      => adc_sample,
			sample_valid => adc_sample_valid,
			reader_busy => adc_reader_busy,
			error_timeout => adc_error
		);

	-- Send switch-selected settings to the external PGA or digital potentiometer.
	spi_control : entity work.SPI_PGA_ATT
		port map (
			clk           => clk_100mhz,
			PGA_CLK       => PGA_CLK,
			PGA_CS        => PGA_CS,
			PGA_SI        => PGA_SI,
			POT_CLK       => POT_CLK,
			POT_CS        => POT_CS,
			POT_SI        => POT_SI,
			Selected_Gain => sw(2 downto 0),
			Selected_Atten => sw(10 downto 3),
			Gain          => gain_pulse,
			atten         => atten_pulse,
			busy          => spi_busy
		);

	-- Keep an LED on after the first valid ADC sample, so a short pulse is visible.
	process (clk_100mhz)
	begin
		if rising_edge(clk_100mhz) then
			if reset = '1' then
				sample_seen <= '0';
			elsif adc_sample_valid = '1' then
				sample_seen <= '1';
			end if;
		end if;
	end process;

	-- Display the sample value and status on the board LEDs.
	led(11 downto 0) <= adc_sample;
	led(12) <= sample_seen;
	led(13) <= adc_reader_busy;
	led(14) <= adc_error;
	led(15) <= spi_busy;
end architecture rtl;
