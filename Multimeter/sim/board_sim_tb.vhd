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
    -- El receptor observa el conector con los tiempos nominales de 800 x 600.
    constant columnas_linea : positive := 1056;
    constant filas_cuadro : positive := 628;
    constant periodo_pixel : time := 25 ns;
    constant periodo_cuadro : time := columnas_linea * filas_cuadro * periodo_pixel;
    constant periodo_medicion : time := 3300 * 1024 * 40 ns;
    signal osc : std_logic := '0';
    signal p1 : std_logic_vector(1 to 24);
    signal p2_io1 : std_logic_vector(3 to 11);
    signal p2_in : std_logic_vector(12 to 15) := (others => '0');
    signal p2_io2 : std_logic_vector(16 to 25);
    signal muestras : std_logic_vector(1 to 3) := (others => '0');
    alias hs : std_logic is p2_io1(7);  -- P79
    alias vs : std_logic is p2_io2(21); -- P99
    -- Referencia independiente: doce caracteres de 8 × 8, en orden de lectura.
    type fuente_ref is array (0 to 11) of bit_vector(0 to 63);
    constant glifos : fuente_ref := (
        x"3C42424242423C00", x"0818080808081C00", x"3C42040810207E00",
        x"3C42020C02423C00", x"0C142444447E0400", x"7C40403C02423C00",
        x"3C40407C42423C00", x"3E02040810101000", x"1C22221C22221C00",
        x"1C2222221E021C00", x"4242422424181800", x"0000000000181800");

    function color_esperado(x, y : natural) return std_logic_vector is
        variable valor, codigo, fila, columna, origen : natural;
    begin
        if x >= 800 or y >= 600 then return "000"; end if;
        if x < 8 or x >= 792 or y < 8 or y >= 592 then return "111"; end if;
        if y mod 200 < 16 or y mod 200 >= 184 then return "000"; end if;

        valor := consignas(y / 200 + 1);
        case x is
            when 40 to 199  => codigo := valor / 100;       origen := 40;
            when 200 to 279 => codigo := 11;                origen := 160;
            when 280 to 439 => codigo := valor / 10 mod 10; origen := 280;
            when 440 to 599 => codigo := valor mod 10;      origen := 440;
            when 600 to 759 => codigo := 10;                origen := 600;
            when others => return "000";
        end case;
        if x < origen + 8 or x >= origen + 152 then return "000"; end if;
        fila := ((y mod 200) - 16) / 24;
        columna := 1 + (x - origen - 8) / 24;
        if glifos(codigo)(8 * fila + columna) = '1' then return "111"; end if;
        return "000";
    end function;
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
        wait for 200 ns;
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
            wait for 40 ns; -- La medición sigue tomando una muestra a 25 MHz.
        end loop;
        wait;
    end process;

    -- Medimos los tiempos entre flancos en P79 y P99, independientemente del RGB.
    medir_h : process
        variable inicio : time;
    begin
        wait until rising_edge(hs);
        loop
            inicio := now;
            wait until falling_edge(hs);
            assert now - inicio = 128 * periodo_pixel
                report "Ancho de HS incorrecto en P79" severity failure;
            wait until rising_edge(hs);
            assert now - inicio = columnas_linea * periodo_pixel
                report "Periodo de linea incorrecto en P79" severity failure;
        end loop;
    end process;

    medir_v : process
        variable inicio : time;
    begin
        wait until rising_edge(vs);
        loop
            inicio := now;
            wait until falling_edge(vs);
            assert now - inicio = 4 * columnas_linea * periodo_pixel
                report "Ancho de VS incorrecto en P99" severity failure;
            wait until rising_edge(vs);
            assert now - inicio = filas_cuadro * columnas_linea * periodo_pixel
                report "Periodo de cuadro incorrecto en P99" severity failure;
        end loop;
    end process;

    capturar : process
        type archivo_binario is file of character;
        file imagen : archivo_binario open write_mode is ARCHIVO_IMAGEN;
        constant salto : character := character'val(10);
        constant cabecera : string := "P6" & salto & "800 600" & salto & "255" & salto;
        variable rgb : std_logic_vector(2 downto 0);
    begin
        for i in cabecera'range loop
            write(imagen, cabecera(i));
        end loop;
        -- Se espera una medición completa y el cuadro en el que se publican las lecturas.
        wait for periodo_medicion;
        wait until rising_edge(vs);
        for y in 601 to filas_cuadro - 1 loop
            wait until falling_edge(hs);
        end loop;
        -- Desde el fin de HS transcurren 88 píxeles hasta la siguiente línea visible.
        wait for 88 * periodo_pixel + periodo_pixel / 2;
        for cuadro in 1 to 2 loop
            for y in 0 to filas_cuadro - 1 loop
                for x in 0 to columnas_linea - 1 loop
                    assert (hs = '1' and x >= 840 and x < 968)
                        or (hs = '0' and (x < 840 or x >= 968))
                        report "Posicion de HS incorrecta" severity failure;
                    assert (vs = '1' and y >= 601 and y < 605)
                        or (vs = '0' and (y < 601 or y >= 605))
                        report "Posicion de VS incorrecta" severity failure;

                    rgb := p2_io2(19) & p2_io2(16) & p2_io1(10); -- P96, P92, P86
                    assert rgb = color_esperado(x, y)
                        report "Pixel incorrecto en cuadro" & integer'image(cuadro) &
                               " x" & integer'image(x) & " y" & integer'image(y)
                        severity failure;
                    if cuadro = 1 and x < 800 and y < 600 then
                        for color in rgb'range loop
                            if rgb(color) = '1' then write(imagen, character'val(255));
                            else write(imagen, character'val(0)); end if;
                        end loop;
                    end if;
                    wait for periodo_pixel;
                end loop;
            end loop;
        end loop;
        file_close(imagen);
        report "Dos cuadros SVGA de 800 x 600 verificados en los pines: HS, VS, texto y fondo." severity note;
        listo <= true;
        wait;
    end process;

    vigilar : process
    begin
        wait until listo for periodo_medicion + 4 * periodo_cuadro;
        assert listo report "No se completo la captura VGA tras una medicion y cuatro cuadros" severity failure;
        wait;
    end process;
end architecture;
