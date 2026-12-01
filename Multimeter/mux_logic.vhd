-- Tres lecturas d.ddV con cinco celdas de 128 x 128 píxeles por fila.
library ieee;
use ieee.numeric_bit.all;

entity mux_logic is
    port (
        pixel_x, pixel_y : in  bit_vector(9 downto 0);
        reg1, reg2, reg3 : in  bit_vector(11 downto 0);
        char_out         : out bit_vector(3 downto 0);
        font_col, font_row : out bit_vector(2 downto 0)
    );
end mux_logic;

architecture structural of mux_logic is
    constant COD_V       : bit_vector(3 downto 0) := "1010";
    constant COD_PUNTO   : bit_vector(3 downto 0) := "1011";
    constant COD_ESPACIO : bit_vector(3 downto 0) := "1100";

    signal lectura : bit_vector(11 downto 0);
    signal bloque_y : unsigned(5 downto 0);
    signal origen_fuente : unsigned(2 downto 0);
    signal fila_texto : bit;
    signal codigo_celda : bit_vector(3 downto 0);
begin
    -- Cada panel ocupa diez bloques de 16 líneas. El texto ocupa los ocho centrales.
    bloque_y <= unsigned(pixel_y(9 downto 4));
    lectura <= reg1 when bloque_y < 10 else
               reg2 when bloque_y < 20 else reg3;
    fila_texto <= '1' when (bloque_y >= 1 and bloque_y <= 8)
                        or (bloque_y >= 11 and bloque_y <= 18)
                        or (bloque_y >= 21 and bloque_y <= 28) else '0';

    with pixel_x(9 downto 7) select
        codigo_celda <= lectura(11 downto 8) when "000",
                        COD_PUNTO            when "001",
                        lectura(7 downto 4)  when "010",
                        lectura(3 downto 0)  when "011",
                        COD_V                when "100",
                        COD_ESPACIO          when others;
    char_out <= codigo_celda when fila_texto = '1' else COD_ESPACIO;

    -- Cada punto de la ROM ocupa 16 x 16 píxeles. Las primeras filas de texto
    -- corresponden a los bloques 1, 11 y 21, cuyos tres bits inferiores son 1, 3 y 5.
    origen_fuente <= "001" when bloque_y < 10 else
                     "011" when bloque_y < 20 else "101";
    font_row <= bit_vector(bloque_y(2 downto 0) - origen_fuente);
    font_col <= pixel_x(6 downto 4);
end structural;
