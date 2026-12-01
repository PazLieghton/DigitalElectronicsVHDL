# Oscilador de 50 MHz de la placa EP2C5.
create_clock -name clk_50 -period 20.000 [get_ports {osc_50mhz}]

# TimeQuest obtiene el reloj de píxel de la configuración física de la PLL.
derive_pll_clocks
derive_clock_uncertainty
