-- Una ventana contiene 3300 bloques de 1024 muestras a 25 MHz.
entity bin_counter is
    port (
        clk : in  bit;
        rst : in  bit;
        tc  : out bit
    );
end bin_counter;

architecture structural of bin_counter is
    signal fin_bloque, fin_decena, ultima_decena : bit;
begin
    muestras : entity work.contador_binario10(estructural)
        generic map (LAST => "1111111111") -- 1023
        port map (clk_i => clk, rst_i => rst, ena_i => '1',
                  q_o => open, ultimo_o => fin_bloque);

    bloques : entity work.bcd_counter(structural)
        port map (clk => clk, rst => rst, ena => fin_bloque,
                  q_out => open, co => fin_decena);

    decenas : entity work.contador_binario10(estructural)
        generic map (LAST => "0101001001") -- 0 a 329
        port map (clk_i => clk, rst_i => rst, ena_i => fin_decena,
                  q_o => open, ultimo_o => ultima_decena);

    -- El pulso coincide con la última muestra. La ventana siguiente empieza en el próximo flanco.
    tc <= fin_decena and ultima_decena;
end structural;
