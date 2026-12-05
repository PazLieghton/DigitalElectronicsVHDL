-- Tres lecturas d.ddV centradas en una pantalla de 800 x 600.
library ieee;
use ieee.numeric_bit.all;

entity mux_logic is
    port (
        grupo_x, pixel_y : in  bit_vector(9 downto 0);
        reg1, reg2, reg3 : in  bit_vector(11 downto 0);
        char_out         : out bit_vector(3 downto 0);
        font_col, font_row : out bit_vector(2 downto 0)
    );
end mux_logic;

architecture structural of mux_logic is
    constant COD_V       : bit_vector(3 downto 0) := "1010";
    constant COD_PUNTO   : bit_vector(3 downto 0) := "1011";
    constant COD_ESPACIO : bit_vector(3 downto 0) := "1100";

    -- Cada columna horizontal del contador representa ocho píxeles.
    type tabla_coord is array (0 to 127) of bit_vector(2 downto 0);
    function columna_celda(local : natural) return natural is
    begin
        if local < 2 then return 0;
        elsif local >= 18 then return 7;
        else return (local - 2) / 2;
        end if;
    end function;

    function columnas return tabla_coord is
        variable tabla : tabla_coord := (others => "000");
        variable local : natural range 0 to 19;
        variable columna : natural range 0 to 7;
    begin
        -- Las cifras ocupan celdas de 160 píxeles. Dos grupos por columna
        -- de la fuente dan puntos de 16 x 16 píxeles, centrados en cada celda.
        for x in 5 to 94 loop
            if x < 25 then
                local := x - 5;
                columna := columna_celda(local);
            elsif x < 35 then
                local := x - 25;
                if local < 3 then columna := 0;
                elsif local < 5 then columna := 3;
                elsif local < 7 then columna := 4;
                else columna := 7;
                end if;
            else
                local := (x - 35) mod 20;
                columna := columna_celda(local);
            end if;
            tabla(x) := bit_vector(to_unsigned(columna, 3));
        end loop;
        return tabla;
    end function;
    function filas return tabla_coord is
        variable tabla : tabla_coord := (others => "111");
    begin
        -- Siete filas visibles, cada una de 16 líneas; los márgenes centran
        -- el carácter en su franja de 200 líneas. La octava fila está vacía.
        for y in 0 to 74 loop
            if y mod 25 >= 5 and y mod 25 < 19 then
                tabla(y) := bit_vector(to_unsigned(((y mod 25) - 5) / 2, 3));
            end if;
        end loop;
        return tabla;
    end function;
    constant col_rom : tabla_coord := columnas;
    constant fila_rom : tabla_coord := filas;
    signal lectura : bit_vector(11 downto 0);
    signal x, y : unsigned(9 downto 0);
begin
    x <= unsigned(grupo_x);
    y <= unsigned(pixel_y);
    lectura <= reg1 when y < 200 else reg2 when y < 400 else reg3;
    char_out <= COD_ESPACIO when y >= 600 or x < 5 or x >= 95 else
                lectura(11 downto 8) when x < 25 else
                COD_PUNTO when x < 35 else
                lectura(7 downto 4) when x < 55 else
                lectura(3 downto 0) when x < 75 else COD_V;

    font_col <= col_rom(to_integer(x(6 downto 0)));
    font_row <= fila_rom(to_integer(y(9 downto 3)));
end structural;
