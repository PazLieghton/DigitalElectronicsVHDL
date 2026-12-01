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
        constant muestras_por_ventana : positive := 330 * 1024;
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
        for ventana in 1 to 6 loop
            lectura_anterior := lectura;
            for i in 0 to muestras_por_ventana - 1 loop
                case ventana is
                    when 1 | 2 | 3 =>
                        -- Alterna entre 1,30 y 2,00 V cada 330 muestras. La media es 1,65 V.
                        if (i / 330) mod 2 = 0 then objetivo := 130; else objetivo := 200; end if;
                    when 4 => objetivo := 330;
                    when 5 => objetivo := 0;
                    when others => objetivo := 219;
                end case;
                residuo := residuo + objetivo;
                if residuo >= 330 then
                    muestra <= '1';
                    residuo := residuo - 330;
                else
                    muestra <= '0';
                end if;
                assert fin_ventana = '0' report "Duracion de ventana insuficiente" severity failure;
                pulso;
                assert lectura = lectura_anterior report "La lectura cambio entre capturas" severity failure;
            end loop;
            assert fin_ventana = '1' report "Falta la captura al cerrar la ventana" severity failure;
            pulso;
            case ventana is
                when 1 | 2 | 3 =>
                    assert lectura = x"165" report "El ruido simetrico altero la media de 1,65 V" severity failure;
                when 4 =>
                    assert lectura = x"330" report "Fallo el escalon a fondo de escala" severity failure;
                when 5 =>
                    assert lectura = x"000" report "Fallo el escalon a cero" severity failure;
                when others =>
                    assert lectura = x"219" report "Fallo el escalon a 2,19 V" severity failure;
            end case;
        end loop;
        report "Medicion verificada: tres ventanas a 1,65 V con ruido, escalones a 3,30, 0 y 2,19 V." severity note;
        wait;
    end process;
end architecture;
