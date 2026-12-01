-- Un canal de medición cuenta las muestras altas durante la ventana común.
entity canal_medicion is
    port (
        clk_i, rst_i, entrada_i, fin_ventana_i : in bit;
        feedback_o : out bit;
        lectura_o : out bit_vector(11 downto 0)
    );
end canal_medicion;

architecture estructural of canal_medicion is
    signal muestra_q, muestra_alta, suma_centesima, cuenta_rst : bit;
    signal resto_altas : bit_vector(9 downto 0);
    signal cuenta_bcd : bit_vector(11 downto 0);
begin
    entrada : entity work.sigma_delta(structural)
        port map (clk => clk_i, rst => rst_i,
                  data_volt_in => entrada_i, data_volt_out => muestra_q);

    -- La red RC recibe la muestra invertida por el pin de realimentación.
    feedback_o <= not muestra_q;

    -- Por cada 1024 muestras altas corresponde una centésima de voltio.
    muestra_alta <= muestra_q and not fin_ventana_i;
    cuenta_rst <= rst_i or fin_ventana_i;
    fraccion : entity work.contador_binario10(estructural)
        generic map (LAST => "1111111111") -- 1023
        port map (clk_i => clk_i, rst_i => cuenta_rst, ena_i => muestra_alta,
                  q_o => resto_altas, ultimo_o => open);

    -- Redondeo al más cercano: el dígito avanza con el pulso alto 512, luego con el 1536, etc.
    suma_centesima <= muestra_alta when resto_altas = "0111111111" else '0';
    contador : entity work.bcd_counter_3d(structural)
        port map (clk => clk_i, rst => cuenta_rst,
                  ena => suma_centesima, q_out => cuenta_bcd);

    -- El registro captura la cuenta en el mismo flanco que pone el contador a cero.
    resultado : entity work.reg_12bit(structural)
        port map (clk => clk_i, rst => rst_i, ena => fin_ventana_i,
                  d_in => cuenta_bcd, q_out => lectura_o);
end estructural;
