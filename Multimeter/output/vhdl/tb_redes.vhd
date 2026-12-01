library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
library std;
use std.env.all;

entity tb_redes is end;
architecture sim of tb_redes is
  signal clk : std_logic := '1';
  signal a8,b8,c8,a6,b6,c6,clr : std_logic := '0';
  signal inputs : unsigned(4 downto 0) := "00000";
  signal enable_n : std_logic := '1';
  signal group_n : std_logic_vector(3 downto 0);
  signal y16,y16_gate : std_logic_vector(15 downto 0);
  signal y32 : std_logic_vector(31 downto 0);

  function decoder_n(width : positive; index : natural; enabled : boolean)
    return std_logic_vector is
    variable out_bits : std_logic_vector(width-1 downto 0) := (others=>'1');
  begin
    if enabled then out_bits(index) := '0'; end if;
    return out_bits;
  end;

  function digits(i : natural; n : positive) return std_logic_vector is
  begin
    return std_logic_vector(to_unsigned(i,n));
  end;
begin
  -- Modelos funcionales de los 74HC139/138 y sus pines de habilitacion.
  group_n <= decoder_n(4,to_integer(inputs(4 downto 3)),enable_n='0');
  y16(7 downto 0) <= decoder_n(8,to_integer(inputs(2 downto 0)),
                              enable_n='0' and inputs(3)='0');
  y16(15 downto 8) <= decoder_n(8,to_integer(inputs(2 downto 0)),
                               enable_n='0' and inputs(3)='1');
  dec_gate: for i in 0 to 15 generate
    y16_gate(i) <= '0' when enable_n='0' and inputs(3 downto 2)=i/4
                            and inputs(1 downto 0)=i mod 4 else '1';
  end generate;
  cascade: for i in 0 to 3 generate
    y32(8*i+7 downto 8*i) <= decoder_n(8,to_integer(inputs(2 downto 0)),
                                     group_n(i)='0');
  end generate;

  -- Cada JK conmuta con el flanco de bajada, con 1 ns de retardo.
  a8 <= not a8 after 1 ns when falling_edge(clk);
  b8 <= not b8 after 1 ns when falling_edge(a8);
  c8 <= not c8 after 1 ns when falling_edge(b8);
  clr <= a6 and b6 after 1 ns;
  a6 <= '0' after 1 ns when clr='1' else not a6 after 1 ns when falling_edge(clk);
  b6 <= not b6 after 1 ns when falling_edge(a6);
  c6 <= not c6 after 1 ns when falling_edge(b6);

  stimulus: process
    type steps is array(natural range <>) of natural;
    constant mod6 : steps := (0,1,2,4,5,6);
    constant states : steps := (5,7,2,6,3);
    variable value, next_d, next_jk, next_t, q, j, k, t : std_logic_vector(2 downto 0);
    variable a,b,c : std_logic;
  begin
    for i in 0 to 31 loop
      inputs <= to_unsigned(i,inputs'length);
      enable_n <= '0'; wait for 2 ns;
      assert y16=decoder_n(16,i mod 16,true) and y16=y16_gate
        report "Decodificadores 10" severity failure;
      assert y32=decoder_n(32,i,true) report "Decodificadores 11" severity failure;
      enable_n<='1'; wait for 2 ns;
      assert y16=x"FFFF" and y16=y16_gate and y32=x"FFFFFFFF"
        report "Habilitacion activa baja" severity failure;
    end loop;
    for i in states'range loop
      value := digits(states(i),3);
      a:=value(2); b:=value(1); c:=value(0);
      j:= "11" & a; k:= b & ((not a) and c) & (a and b);
      t:= b & ((not b) or ((not a) and c)) & (a and b);
      next_d := ((not b) or (not a)) & ((not c) or a)
                & ((not b) or ((not a) and c) or (a and (not c)));
      q := value;
      next_jk := (j and not q) or (not k and q);
      next_t := q xor t;
      assert next_d=digits(states((i+1) mod 5),3)
        and next_d=next_jk and next_d=next_t
        report "Contador sincronico del punto 5" severity failure;
    end loop;
    for i in 1 to 8 loop
      clk<='0';
      wait for 1.5 ns;
      if i=3 or i=6 then
        assert a6='1' and b6='1' and clr='0' severity failure;
        wait for 1 ns;
        assert a6='1' and clr='1' severity failure;
        wait for 1 ns;
        assert a6='0' and b6='1' and clr='1' severity failure;
        wait for 1 ns;
        assert b6='0' and clr='0' severity failure;
        wait for 1 ns;
      else
        wait for 4 ns;
      end if;
      assert (c6 & b6 & a6)=digits(mod6(i mod 6),3)
        report "Cascada con CLR (punto 7)" severity failure;
      assert (c8 & b8 & a8)=digits(i mod 8,3)
        report "Cascada modulo 8 (punto 6)" severity failure;
      clk<='1'; wait for 4.5 ns;
    end loop;
    report "OK: decodificadores 10-11 y secuenciales 5-7" severity note;
    finish;
  end process;
end;