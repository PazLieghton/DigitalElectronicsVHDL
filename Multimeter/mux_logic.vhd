-- Tres lecturas d.ddV con cinco celdas de 160 x 200 píxeles por fila.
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

    -- Quartus calcula estas dos tablas al sintetizar. Cada posición representa
    -- ocho píxeles horizontales u ocho líneas verticales.
    type tabla_coord is array (0 to 127) of bit_vector(2 downto 0);
    function columnas return tabla_coord is
        variable tabla : tabla_coord := (others => "000");
    begin
        for x in 0 to 99 loop
            tabla(x) := bit_vector(to_unsigned(((x mod 20) + 2) / 3, 3));
        end loop;
        return tabla;
    end function;
    function filas return tabla_coord is
        variable tabla : tabla_coord := (others => "111");
    begin
        for y in 0 to 74 loop
            if y mod 25 < 24 then
                tabla(y) := bit_vector(to_unsigned((y mod 25) / 3, 3));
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
    char_out <= COD_ESPACIO when y >= 600 or x >= 100 else
                lectura(11 downto 8) when x < 20 else
                COD_PUNTO when x < 40 else
                lectura(7 downto 4) when x < 60 else
                lectura(3 downto 0) when x < 80 else COD_V;

    -- La última fila de la fuente está vacía y completa el margen entre lecturas.
    font_col <= col_rom(to_integer(x(6 downto 0)));
    font_row <= fila_rom(to_integer(y(9 downto 3)));
end structural;
