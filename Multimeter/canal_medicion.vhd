-- Un canal de medición cuenta las muestras altas durante la ventana común.
entity canal_medicion is
    port (
        clk_i, rst_i, entrada_i, fin_ventana_i : in bit;
        feedback_o : out bit;
        lectura_o : out bit_vector(11 downto 0)
    );
end canal_medicion;

architecture estructural of canal_medicion is
    signal muestra_q, muestra_sync, ultima_alta, fin_bloque_alto, suma_centesima : bit;
    signal borrar_fraccion, publicar, borrar_bcd : bit;
    signal bloques_altos : bit_vector(3 downto 0);
    signal cuenta_bcd : bit_vector(11 downto 0);
begin
    entrada : entity work.sigma_delta(structural)
        port map (clk => clk_i, rst => rst_i,
                  data_volt_in => entrada_i, data_volt_out => muestra_q);

    -- La red RC recibe la muestra invertida por el pin de realimentación.
    feedback_o <= not muestra_q;

    -- La realimentación usa la primera etapa. Los contadores reciben la muestra
    -- después de un flanco adicional para estabilizarla dentro del circuito.
    sincronizar_muestra : entity work.ffd(ffd_arq)
        port map (clk => clk_i, rst => rst_i, d => muestra_q, q => muestra_sync);

    -- Una centésima equivale a diez bloques de 1024 muestras altas.
    borrar_fraccion <= rst_i or fin_ventana_i;
    fraccion : entity work.contador_binario10(estructural)
        generic map (LAST => "1111111111") -- 1023
        port map (clk_i => clk_i, rst_i => borrar_fraccion, ena_i => muestra_sync,
                  q_o => open, ultimo_o => ultima_alta);
    fin_bloque_alto <= muestra_sync and ultima_alta;
    bloques : entity work.bcd_counter(structural)
        port map (clk => clk_i, rst => borrar_fraccion, ena => fin_bloque_alto,
                  q_out => bloques_altos, co => open);

    -- Al completar el quinto bloque de cada decena, la fracción redondea hacia arriba.
    suma_centesima <= fin_bloque_alto when bloques_altos = "0100" else '0';
    borrar_bcd <= rst_i or publicar;
    contador : entity work.bcd_counter_3d(structural)
        port map (clk => clk_i, rst => borrar_bcd,
                  ena => suma_centesima, q_out => cuenta_bcd);

    -- La última muestra aún puede sumar una centésima. En el flanco siguiente se guarda
    -- el BCD completo mientras la fracción cuenta la primera muestra de la nueva ventana.
    retardo_captura : entity work.ffd(ffd_arq)
        port map (clk => clk_i, rst => rst_i, d => fin_ventana_i, q => publicar);
    resultado : entity work.reg_12bit(structural)
        port map (clk => clk_i, rst => rst_i, ena => publicar,
                  d_in => cuenta_bcd, q_out => lectura_o);
end estructural;
