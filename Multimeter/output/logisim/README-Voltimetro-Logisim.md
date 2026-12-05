# Voltímetro EP2C5 en Logisim Evolution

Abrí `Voltimetro_EP2C5_Logisim.circ` con Logisim Evolution 4.1 o posterior. El circuito principal expone la interfaz de `Voltimetro_toplevel`; los circuitos `Fuente_01_*` a `Fuente_15_*` muestran el código original de cada archivo VHDL.

## Señales del circuito principal

- `clk_i`: reloj de 50 MHz.
- `rst_i`: reset del núcleo.
- `data_volt_in_i[2:0]`: las tres entradas digitales del muestreo sigma-delta.
- `data_volt_out_o[2:0]`: las tres salidas de realimentación sigma-delta.
- `hs_o`, `vs_o`, `red_o`, `grn_o`, `blu_o`: señales VGA.

El componente `Voltimetro_toplevel_Logisim` adapta los puertos `std_logic` que admite Logisim a los puertos `bit` del VHDL original. El adaptador instancia el núcleo; no reemplaza los fuentes de Quartus. La entrada es digital: este proyecto no modela el voltaje analógico ni el circuito RC de la placa.

## Simulación VHDL

El `.circ` no es una conversión automática a compuertas. Para ejecutar el bloque VHDL, Logisim Evolution necesita un simulador externo ModelSim/Questa configurado. En la biblioteca `work`, compilá estos fuentes en este orden y compilá el adaptador al final:

1. `ffd.vhd`
2. `contador_binario10.vhd`
3. `bcd_counter.vhd`
4. `bcd_counter_3d.vhd`
5. `reg_12bit.vhd`
6. `sigma_delta.vhd`
7. `mux_logic.vhd`
8. `ROM_EP2C5.vhd`
9. `bin_counter.vhd`
10. `canal_medicion.vhd`
11. `Vga_lab.vhd`
12. `Voltimetro.vhd`
13. `Voltimetro_toplevel.vhd`
14. `Voltimetro_toplevel_Logisim.vhd`

`acyiib.vhd` y `acyiib_impl.vhd` son el wrapper físico de la placa y no hacen falta para este circuito de núcleo. Los 15 fuentes originales, incluidos esos dos, están incluidos sin cambios en `VHDL_original/` dentro del ZIP y como páginas de referencia en el `.circ`.

## Pines del wrapper EP2C5

- Entradas de canal: CH1 P89, CH2 P88, CH3 P100.
- Realimentación: CH1 P87, CH2 P74, CH3 P75.
- VGA: HS P79, VS P99, R P96, G P92, B P86.
