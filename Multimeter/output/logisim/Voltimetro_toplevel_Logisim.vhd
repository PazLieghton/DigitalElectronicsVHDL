library ieee;
use ieee.std_logic_1164.all;

entity Voltimetro_toplevel_Logisim is
    port (
        clk_i : in std_logic;
        rst_i : in std_logic;
        data_volt_in_i : in std_logic_vector(2 downto 0);
        data_volt_out_o : out std_logic_vector(2 downto 0);
        hs_o : out std_logic;
        vs_o : out std_logic;
        red_o : out std_logic;
        grn_o : out std_logic;
        blu_o : out std_logic
    );
end Voltimetro_toplevel_Logisim;

architecture adaptador of Voltimetro_toplevel_Logisim is
    signal clk_bit, rst_bit : bit;
    signal entradas_bit, salidas_bit : bit_vector(2 downto 0);
    signal hs_bit, vs_bit, rojo_bit, verde_bit, azul_bit : bit;
begin
    clk_bit <= to_bit(clk_i);
    rst_bit <= to_bit(rst_i);
    entradas_bit <= to_bitvector(data_volt_in_i);

    nucleo : entity work.Voltimetro_toplevel(Voltimetro_toplevel_arq)
        port map (
            clk_i => clk_bit,
            rst_i => rst_bit,
            data_volt_in_i => entradas_bit,
            data_volt_out_o => salidas_bit,
            hs_o => hs_bit,
            vs_o => vs_bit,
            red_o => rojo_bit,
            grn_o => verde_bit,
            blu_o => azul_bit
        );

    data_volt_out_o <= to_stdlogicvector(salidas_bit);
    hs_o <= to_stdulogic(hs_bit);
    vs_o <= to_stdulogic(vs_bit);
    red_o <= to_stdulogic(rojo_bit);
    grn_o <= to_stdulogic(verde_bit);
    blu_o <= to_stdulogic(azul_bit);
end adaptador;
