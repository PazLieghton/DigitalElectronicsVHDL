-- Prueba del canal y de su temporizador con una señal digital de densidad conocida.
entity medicion_tb is
end entity;

architecture prueba of medicion_tb is
    signal clk, rst, muestra, fin_ventana : bit := '0';
    signal lectura : bit_vector(11 downto 0);
begin
    temporizador : entity work.bin_counter(structural)
        port map (clk => clk, rst => rst, tc => fin_ventana);
    canal : entity work.canal_medicion(estructural)
        port map (clk_i => clk, rst_i => rst, entrada_i => muestra,
                  fin_ventana_i => fin_ventana, feedback_o => open, lectura_o => lectura);

    probar : process
        constant muestras_por_ventana : positive := 330;
        type valores is array (natural range <>) of natural;
        constant puntos : valores := (165, 330, 0, 219);
        type lecturas is array (natural range <>) of bit_vector(11 downto 0);
        constant esperadas : lecturas := (x"165", x"330", x"000", x"219");
        variable residuo : natural := 0;
        variable objetivo : natural;
        variable lectura_anterior : bit_vector(11 downto 0);
        procedure pulso is
        begin
            wait for 20 ns;
            clk <= '1';
            wait for 20 ns;
            clk <= '0';
        end procedure;
    begin
        rst <= '1';
        pulso;
        rst <= '0';
        for k in puntos'range loop
            objetivo := puntos(k);
            -- La primera ventana incluye la transición de entrada al nuevo nivel.
            for ventana in 1 to 2 loop
                lectura_anterior := lectura;
                for i in 1 to muestras_por_ventana loop
                    residuo := residuo + objetivo;
                    if residuo >= 330 then
                        muestra <= '1';
                        residuo := residuo - 330;
                    else
                        muestra <= '0';
                    end if;
                    assert fin_ventana = '0' report "Ventana corta" severity failure;
                    pulso;
                    assert lectura = lectura_anterior report "Cambio entre capturas" severity failure;
                end loop;
                assert fin_ventana = '1' report "Falta la captura" severity failure;
                pulso;
            end loop;
            assert lectura = esperadas(k) report "Lectura incorrecta" severity failure;
        end loop;
        report "Verificados 1,65 V, 3,30 V, 0,00 V y 2,19 V." severity note;
        wait;
    end process;
end architecture;
