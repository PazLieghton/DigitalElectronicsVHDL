-- Una conversión abarca 330 bloques de 1024 muestras y un flanco de captura.
entity bin_counter is
    port (
        clk : in  bit;
        rst : in  bit;
        tc  : out bit
    );
end bin_counter;

architecture structural of bin_counter is
    signal fin_bloque, fin_ventana, borrar : bit;
begin
    borrar <= rst or fin_ventana;

    muestras : entity work.contador_binario10(estructural)
        generic map (LAST => "1111111111") -- 1023
        port map (clk_i => clk, rst_i => borrar, ena_i => '1',
                  q_o => open, ultimo_o => fin_bloque);

    -- Al completar el bloque 330, el flanco siguiente guarda la lectura y reinicia ambos contadores.
    bloques : entity work.contador_binario10(estructural)
        generic map (LAST => "0101001010") -- 330
        port map (clk_i => clk, rst_i => borrar, ena_i => fin_bloque,
                  q_o => open, ultimo_o => fin_ventana);

    tc <= fin_ventana;
end structural;
