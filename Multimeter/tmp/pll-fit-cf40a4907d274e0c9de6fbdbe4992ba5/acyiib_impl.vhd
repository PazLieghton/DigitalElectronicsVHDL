library ieee;
use ieee.std_logic_1164.all;
library altera_mf;
use altera_mf.altera_mf_components.all;

-- Conexiones entre la placa EP2C5 y los tres canales del voltímetro.
architecture voltimetro_3canales of acyiib is
    signal clk_bit : bit;
    signal reloj_pll : std_logic_vector(4 downto 0);
    signal entrada_pll : std_logic_vector(1 downto 0);
    signal enganchado : std_logic;
    signal listo : std_logic_vector(1 downto 0) := "00";
    signal reinicio : bit;
    signal entradas, salidas : bit_vector(2 downto 0);
    signal hs, vs, rojo, verde, azul : bit;
begin
    -- 50 MHz × 63 / 125 = 25,2 MHz: 800 × 525 pulsos por cuadro a 60 Hz.
    entrada_pll <= '0' & osc_50mhz;
    reloj_video : altpll
        generic map (
            intended_device_family => "Cyclone II", operation_mode => "NORMAL",
            inclk0_input_frequency => 20000, clk0_multiply_by => 63,
            clk0_divide_by => 125, compensate_clock => "CLK0",
            width_clock => 5, port_locked => "PORT_USED")
        port map (inclk => entrada_pll, clk => reloj_pll, locked => enganchado);
    clk_bit <= to_bit(reloj_pll(0));

    -- Al perder enganche se solicita el reinicio. Se libera en el dominio de píxel.
    process (reloj_pll(0), enganchado)
    begin
        if enganchado /= '1' then
            listo <= "00";
        elsif rising_edge(reloj_pll(0)) then
            listo <= listo(0) & '1';
        end if;
    end process;
    reinicio <= not to_bit(listo(1));
    -- Entrada de muestreo y salida de realimentación de cada red RC.
    entradas(0) <= to_bit(pin89);
    pin87 <= to_stdulogic(salidas(0));
    entradas(1) <= to_bit(pin88);
    pin74 <= to_stdulogic(salidas(1));
    entradas(2) <= to_bit(pin100);
    pin75 <= to_stdulogic(salidas(2));

    -- El núcleo recibe el reloj de píxel de la PLL directamente.
    nucleo : entity work.Voltimetro(estructural)
        port map (clk_i => clk_bit, rst_i => reinicio,
                  data_volt_in_i => entradas, data_volt_out_o => salidas,
                  hs_o => hs, vs_o => vs, red_o => rojo, grn_o => verde, blu_o => azul);

    pin79 <= to_stdulogic(hs);
    pin99 <= to_stdulogic(vs);
    pin96 <= to_stdulogic(rojo);
    pin92 <= to_stdulogic(verde);
    pin86 <= to_stdulogic(azul);

    -- P100 es bidireccional y se usa como entrada. Su salida queda en alta impedancia.
    pin100 <= 'Z';

    -- Pines bidireccionales sin uso.
    p1 <= (others => 'Z');
    pin73 <= 'Z';
    pin76 <= 'Z';
    p2_io1(8 to 9) <= (others => 'Z');
    p2_io2(17 to 18) <= (others => 'Z');
    p2_io2(20) <= 'Z';
    p2_io2(23 to 25) <= (others => 'Z');
end voltimetro_3canales;
