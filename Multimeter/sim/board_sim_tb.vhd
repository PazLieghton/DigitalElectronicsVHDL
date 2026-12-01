library ieee;
use ieee.std_logic_1164.all;

-- Se estimula la placa por sus entradas y se mide el vídeo en los pines del conector.
entity board_sim_tb is
    generic (
        CANAL1_CV : natural range 0 to 330 := 42;
        CANAL2_CV : natural range 0 to 330 := 165;
        CANAL3_CV : natural range 0 to 330 := 330;
        ARCHIVO_IMAGEN : string := "imagen.ppm"
    );
end entity;

architecture prueba of board_sim_tb is
    type tres_naturales is array (1 to 3) of natural;
    constant consignas : tres_naturales := (CANAL1_CV, CANAL2_CV, CANAL3_CV);
    constant periodo_pixel : time := 40 ns;
    signal osc : std_logic := '0';
    signal p1 : std_logic_vector(1 to 24);
    signal p2_io1 : std_logic_vector(3 to 11);
    signal p2_in : std_logic_vector(12 to 15) := (others => '0');
    signal p2_io2 : std_logic_vector(16 to 25);
    signal muestras : std_logic_vector(1 to 3) := (others => '0');
    alias hs : std_logic is p2_io1(7);  -- P79
    alias vs : std_logic is p2_io2(21); -- P99
    signal listo : boolean := false;
begin
    placa : entity work.acyiib(voltimetro_3canales)
        port map (osc, p1, p2_io1, p2_in, p2_io2);

    osc <= not osc after 10 ns when not listo else '0';
    p2_in(13) <= muestras(1);  -- P89
    p2_in(12) <= muestras(2);  -- P88
    p2_io2(22) <= muestras(3); -- P100

    estimular : process
        variable residuo : tres_naturales := (others => 0);
        variable patron : std_logic_vector(1 to 3);
    begin
        -- Un nivel distinto en cada pin por turno comprueba incluso el orden de los canales.
        wait for 1 ms;
        for canal in consignas'range loop
            patron := (others => '0');
            patron(canal) := '1';
            muestras <= patron;
            wait for 200 ns;
            assert (p2_io1(11) & p2_io1(4) & p2_io1(5)) = not patron
                report "Realimentacion incorrecta en P87, P74 o P75" severity failure;
        end loop;
        while not listo loop
            for canal in consignas'range loop
                residuo(canal) := residuo(canal) + consignas(canal);
                if residuo(canal) >= 330 then
                    residuo(canal) := residuo(canal) - 330;
                    muestras(canal) <= '1';
                else
                    muestras(canal) <= '0';
                end if;
            end loop;
            wait for periodo_pixel;
        end loop;
        wait;
    end process;

    -- Los límites en tiempo comprueban la frecuencia real además de contar píxeles.
    -- Corresponden al modo VGA 640 x 480 a 59,94 Hz, con tolerancia del 0,5 %.
    medir_h : process
        variable inicio, anterior : time;
    begin
        wait until falling_edge(hs);
        anterior := now;
        loop
            wait until rising_edge(hs);
            assert now - anterior >= 3794 ns and now - anterior <= 3833 ns
                report "Ancho de HS fuera de tolerancia en P79" severity failure;
            wait until falling_edge(hs);
            inicio := now;
            assert inicio - anterior >= 31619 ns and inicio - anterior <= 31937 ns
                report "Periodo de linea fuera de tolerancia en P79" severity failure;
            anterior := inicio;
        end loop;
    end process;

    medir_v : process
        variable anterior : time;
    begin
        wait until falling_edge(vs);
        anterior := now;
        loop
            wait until rising_edge(vs);
            assert now - anterior >= 63237 ns and now - anterior <= 63874 ns
                report "Ancho de VS fuera de tolerancia en P99" severity failure;
            wait until falling_edge(vs);
            assert now - anterior >= 16599500 ns and now - anterior <= 16766500 ns
                report "Periodo de cuadro fuera de tolerancia en P99" severity failure;
            anterior := now;
        end loop;
    end process;

    capturar : process
        type archivo_binario is file of character;
        file imagen : archivo_binario open write_mode is ARCHIVO_IMAGEN;
        constant salto : character := character'val(10);
        constant cabecera : string := "P6" & salto & "640 480" & salto & "255" & salto;
        variable rgb : std_logic_vector(2 downto 0);
    begin
        for i in cabecera'range loop
            write(imagen, cabecera(i));
        end loop;
        -- Tras dos flancos VS ya se publicó una ventana completa con las tres consignas.
        wait until falling_edge(vs);
        wait until falling_edge(vs);
        for y in 490 to 524 loop
            wait until rising_edge(hs);
        end loop;
        -- HS sube en x = 751. El primer píxel visible llega después del pórtico trasero.
        wait for 43 * periodo_pixel + periodo_pixel / 2;
        for y in 0 to 524 loop
            for x in 0 to 793 loop
                assert (hs = '0' and x >= 656 and x < 751)
                    or (hs = '1' and (x < 656 or x >= 751))
                    report "Posicion de HS incorrecta" severity failure;
                assert (vs = '0' and y >= 490 and y < 492)
                    or (vs = '1' and (y < 490 or y >= 492))
                    report "Posicion de VS incorrecta" severity failure;

                rgb := p2_io2(19) & p2_io2(16) & p2_io1(10); -- P96, P92, P86
                if x >= 640 or y >= 480 then
                    assert rgb = "000" report "Color fuera del area visible" severity failure;
                else
                    for color in rgb'range loop
                        case rgb(color) is
                            when '0' => write(imagen, character'val(0));
                            when '1' => write(imagen, character'val(255));
                            when others => assert false report "Salida RGB indefinida" severity failure;
                        end case;
                    end loop;
                    assert rgb = "111" or rgb = "000"
                        report "Color inesperado en el texto monocromo" severity failure;
                    if y mod 160 < 16 or y mod 160 >= 144 then
                        assert rgb = "000" report "Pixel fuera de las cifras" severity failure;
                    end if;
                end if;
                -- Se vuelve a tomar fase en cada línea, como un receptor con sincronismo externo.
                if x = 750 then
                    wait until rising_edge(hs);
                    wait for periodo_pixel / 2;
                else
                    wait for periodo_pixel;
                end if;
            end loop;
        end loop;
        file_close(imagen);
        report "Sincronismos en P79/P99, captura de 640 x 480 y fondo de las tres lecturas verificados." severity note;
        listo <= true;
        wait;
    end process;

    vigilar : process
    begin
        wait until listo for 60 ms;
        assert listo report "No se completo la captura VGA en 60 ms" severity failure;
        wait;
    end process;
end architecture;
