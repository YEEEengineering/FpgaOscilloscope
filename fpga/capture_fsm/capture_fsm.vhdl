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
        d_sample       : in std_logic_vector(15 downto 0);
        d_sample_valid : in std_logic;
        trigger_detected : in std_logic;

        -- From Config Registers
        restart : in std_logic;
        force_trigger  : in std_logic;
        trigger_mode : in std_logic;
        main_decimation : in std_logic_vector(15 downto 0);
        trigger_level : in std_logic_vector(11 downto 0);
        streaming_decimation : in std_logic_vector(15 downto 0);

        -- From Dumping Machine
        dump_done : in std_logic;

        -- To RAM write port
        data_in      : out std_logic_vector(15 downto 0);
        address_in   : out std_logic_vector(ADDR_BITS - 1 downto 0);
        write_enable : out std_logic;

        -- To Dumping Machine
        first_capture_address : out std_logic_vector( ADDR_BITS - 1 downto 0);
        

        -- To Mux and dumping machine
        capture_done : out std_logic
    );
end entity capture_fsm;
