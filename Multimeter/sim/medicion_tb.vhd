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
        constant muestras_por_ventana : positive := 3300 * 1024;
        type tabla_bcd is array (positive range <>) of bit_vector(11 downto 0);
        constant resultados : tabla_bcd := (x"165", x"330", x"000", x"001", x"000", x"001", x"219");
        variable residuo : natural := 0;
        variable objetivo : natural;
        variable lectura_esperada : bit_vector(11 downto 0) := x"000";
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
        for ventana in resultados'range loop
            for i in 0 to muestras_por_ventana - 1 loop
                case ventana is
                    when 1 =>
                        -- Alterna entre 1,30 y 2,00 V cada 330 muestras. La media es 1,65 V.
                        if (i / 330) mod 2 = 0 then objetivo := 130; else objetivo := 200; end if;
                    when 2 => objetivo := 330;
                    when 3 =>
                        -- El biestable de entrada entrega este último pulso en la próxima ventana.
                        if i = muestras_por_ventana - 1 then objetivo := 330; else objetivo := 0; end if;
                    when 4 | 5 | 6 =>
                        -- 5119 altas; en la cuarta se suma la primera muestra y en la sexta, la última.
                        if i < 5119 or (ventana = 6 and i = muestras_por_ventana - 2) then
                            objetivo := 330;
                        else
                            objetivo := 0;
                        end if;
                    when others => objetivo := 219;
                end case;
                residuo := residuo + objetivo;
                if residuo >= 330 then
                    muestra <= '1';
                    residuo := residuo - 330;
                else
                    muestra <= '0';
                end if;
                assert (fin_ventana = '1') = (i = muestras_por_ventana - 1)
                    report "Fin de ventana fuera de la muestra 3379200" severity failure;
                pulso;
                assert lectura = lectura_esperada
                    report "Lectura incorrecta en ventana" & integer'image(ventana) &
                           ", muestra" & integer'image(i) severity failure;
            end loop;
            lectura_esperada := resultados(ventana);
        end loop;
        pulso;
        assert lectura = lectura_esperada report "Ultima lectura incorrecta" severity failure;
        report "Ventanas continuas de 3300 bloques: escala, redondeo y muestras de los extremos verificados." severity note;
        wait;
    end process;
end architecture;
