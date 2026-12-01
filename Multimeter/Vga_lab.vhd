-- Salida analógica SVGA de 800 x 600 (VESA DMT 09h) con reloj interno de 25 MHz.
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
    signal grupo_x, v : bit_vector(9 downto 0);
    signal pixel_x, pixel_y : bit_vector(9 downto 0);
    signal fin_grupo, ultimo_grupo : bit;
    signal fin_linea, fin_cuadro, captura_cuadro : bit;
    signal reg1_frame, reg2_frame, reg3_frame : bit_vector(11 downto 0);
    signal font_col, font_row : bit_vector(2 downto 0);
    signal hs, vs, punto_rom : bit;
    signal caracter : bit_vector(3 downto 0);

begin
    -- Ocho píxeles SVGA a 40 MHz duran 200 ns, exactamente cinco ciclos a 25 MHz.
    -- Las cifras cambian de color cada 16 píxeles. Sus bordes y los de sincronismo
    -- se pueden generar en los límites de estos grupos de ocho píxeles.
    tiempo_grupo : entity work.contador_binario10(estructural)
        generic map (LAST => "0000000100") -- 5 ciclos por grupo
        port map (clk_i => clk_i, rst_i => '0', ena_i => '1',
                  q_o => open, ultimo_o => fin_grupo);

    horizontal : entity work.contador_binario10(estructural)
        generic map (LAST => "0010000011") -- 132 grupos por línea
        port map (clk_i => clk_i, rst_i => '0', ena_i => fin_grupo,
                  q_o => grupo_x, ultimo_o => ultimo_grupo);
    fin_linea <= fin_grupo and ultimo_grupo;

    -- El contador vertical avanza un paso al terminar cada línea.
    vertical : entity work.contador_binario10(estructural)
        generic map (LAST => "1001110011") -- 628 líneas por cuadro
        port map (clk_i => clk_i, rst_i => '0', ena_i => fin_linea,
                  q_o => v, ultimo_o => fin_cuadro);

    -- HS es positivo en los píxeles 840 a 967. VS es positivo en las líneas 601 a 604.
    hs <= '1' when unsigned(grupo_x) >= 105 and unsigned(grupo_x) < 121 else '0';
    vs <= '1' when unsigned(v) >= 601 and unsigned(v) < 605 else '0';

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

    -- El texto ocupa los 640 x 480 píxeles centrales. Fuera se selecciona un espacio.
    pixel_x <= bit_vector(unsigned(grupo_x(6 downto 0)) - 10) & "000"
               when unsigned(grupo_x) >= 10 and unsigned(grupo_x) < 90 else (others => '1');
    pixel_y <= bit_vector(unsigned(v) - 60)
               when unsigned(v) >= 60 and unsigned(v) < 540 else (others => '1');
    texto : entity work.mux_logic(structural)
        port map (pixel_x => pixel_x, pixel_y => pixel_y,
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
