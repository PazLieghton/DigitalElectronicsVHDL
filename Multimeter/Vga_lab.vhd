-- Salida VGA de 640 x 480 píxeles con reloj de 25 MHz y sincronismos activos en bajo.
library ieee;
use ieee.numeric_bit.all;

entity Vga_lab is
    port (
        clk_i : in bit;
        reg1_i, reg2_i, reg3_i : in bit_vector(11 downto 0);
        hs_o, vs_o, red_o, grn_o, blu_o : out bit
    );
end Vga_lab;

architecture estructural of Vga_lab is
    signal h, v : bit_vector(9 downto 0);
    signal fin_linea, fin_cuadro, captura_cuadro : bit;
    signal reg1_frame, reg2_frame, reg3_frame : bit_vector(11 downto 0);
    signal font_col, font_row : bit_vector(2 downto 0);
    signal hs, vs, punto_rom : bit;
    signal caracter : bit_vector(3 downto 0);

begin
    -- A 25 MHz, 794 ciclos dan 31,76 µs por línea. Los 640 píxeles de imagen
    -- van seguidos por 16 de espera, 95 de sincronismo y 43 de espera.
    horizontal : entity work.contador_binario10(estructural)
        generic map (LAST => "1100011001") -- 793
        port map (clk_i => clk_i, rst_i => '0', ena_i => '1',
                  q_o => h, ultimo_o => fin_linea);

    -- El contador vertical avanza un paso al terminar cada línea.
    vertical : entity work.contador_binario10(estructural)
        generic map (LAST => "1000001100") -- 524
        port map (clk_i => clk_i, rst_i => '0', ena_i => fin_linea,
                  q_o => v, ultimo_o => fin_cuadro);

    -- Intervalos de sincronismo del modo 640 x 480, activos en bajo.
    hs <= '0' when unsigned(h) >= 656 and unsigned(h) < 751 else '1';
    vs <= '0' when unsigned(v) >= 490 and unsigned(v) < 492 else '1';

    -- Las tres lecturas cambian juntas entre dos cuadros.
    captura_cuadro <= fin_linea and fin_cuadro;
    frame1 : entity work.reg_12bit(structural)
        port map (clk => clk_i, rst => '0', ena => captura_cuadro,
                  d_in => reg1_i, q_out => reg1_frame);
    frame2 : entity work.reg_12bit(structural)
        port map (clk => clk_i, rst => '0', ena => captura_cuadro,
                  d_in => reg2_i, q_out => reg2_frame);
    frame3 : entity work.reg_12bit(structural)
        port map (clk => clk_i, rst => '0', ena => captura_cuadro,
                  d_in => reg3_i, q_out => reg3_frame);

    texto : entity work.mux_logic(structural)
        port map (pixel_x => h, pixel_y => v,
                  reg1 => reg1_frame, reg2 => reg2_frame, reg3 => reg3_frame,
                  char_out => caracter, font_col => font_col, font_row => font_row);

    fuente : entity work.ROM(ROM_arq)
        port map (clk => clk_i, char_address => caracter,
                  font_col => font_col, font_row => font_row, data_out => punto_rom);

    -- La ROM registra un píxel por flanco. HS y VS llevan el mismo retardo.
    ret_hs : entity work.ffd(ffd_arq)
        port map (clk => clk_i, rst => '0', d => hs, q => hs_o);
    ret_vs : entity work.ffd(ffd_arq)
        port map (clk => clk_i, rst => '0', d => vs, q => vs_o);

    red_o <= punto_rom;
    grn_o <= punto_rom;
    blu_o <= punto_rom;
end estructural;
