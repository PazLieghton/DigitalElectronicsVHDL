library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
library std;
use std.env.all;

entity tb_logica is end;
architecture sim of tb_logica is
  signal a,b,c,d : std_logic := '0';
  signal f2a,f2b,f2c,f2d, nb,na,nc,p,u,v,f,fixed : std_logic;
  signal f22a,f22b,f22c,f22safe, r22p,r22q,r22cd : std_logic;
  signal consensus_a,consensus_b,consensus_c : std_logic;
  signal ena : std_logic := '0';
  signal dec,dec_e : std_logic_vector(3 downto 0);
  signal sm,co : std_logic;
  signal x,clk : std_logic := '0';
  signal qa : std_logic_vector(1 downto 0) := "01";
  signal qb : std_logic_vector(1 downto 0) := "00";
  signal y1,y2 : std_logic;

  function bits(n : natural; width : positive) return std_logic_vector is
  begin
    return std_logic_vector(to_unsigned(n,width));
  end;
begin
  f2a <= ((not a) and b) or ((not a) and (not b) and c);
  f2b <= ((not a) and c) or ((not d) and a) or ((not b) and (not c));
  f2c <= d or ((not a) and ((not b) or c));
  f2d <= (a and b) or ((not b) and c) or ((not c) and d) or ((not d) and a);
  na <= transport not a after 1 ns;
  nb <= transport not b after 1 ns;
  nc <= transport not c after 1 ns;

  -- Boole 22: una etapa por compuerta.
  f22a <= transport a and na after 1 ns;
  f22b <= transport a or na after 1 ns;
  r22p <= transport nb and c after 1 ns;
  r22q <= transport b and d after 1 ns;
  r22cd <= transport c and d after 1 ns;
  f22c <= transport na or r22p or r22q after 1 ns;
  f22safe <= transport na or r22p or r22q or r22cd after 1 ns;

  -- Boole 23: ramas originales y consensos.
  p <= transport na and nb and d after 1 ns;
  u <= transport b and nc after 1 ns;
  v <= transport a and c after 1 ns;
  f <= transport p or u or v after 1 ns;
  consensus_a <= transport nb and c and d after 1 ns;
  consensus_b <= transport na and nc and d after 1 ns;
  consensus_c <= transport a and b after 1 ns;
  fixed <= transport p or u or v or consensus_a or consensus_b or consensus_c after 1 ns;
  dec(0) <= (not a) and (not b);
  dec(1) <= (not a) and b;
  dec(2) <= a and (not b);
  dec(3) <= a and b;
  dec_e <= dec when ena='1' else "0000";
  with std_logic_vector'(a & b) select sm <= c when "00"|"11", not c when "01"|"10", 'X' when others;
  co <= (a and b) or ((a or b) and c);

  y1 <= x and qa(1) and qa(0);
  y2 <= x and qb(1) and qb(0);
  ff: process(clk)
  begin
    if rising_edge(clk) then
      qa(1) <= (not x) and (not qa(0));
      qa(0) <= (not x) and (qa(1) or qa(0));
      qb(1) <= qb(1) xor (qb(0) and x);
      qb(0) <= qb(0) xor x;
    end if;
  end process;

  stimulus: process
    constant wa : std_logic_vector(0 to 7) := "01110000";
    constant wb : std_logic_vector(0 to 15) := "1111001111101010";
    constant wc : std_logic_vector(0 to 15) := "1111011101010101";
    constant wd : std_logic_vector(0 to 15) := "0111010011111111";
    constant x1 : std_logic_vector(0 to 6) := "1001001";
    constant x2 : std_logic_vector(0 to 6) := "1101101";
    constant ey1 : std_logic_vector(0 to 6) := "0001001";
    constant ey2 : std_logic_vector(0 to 6) := "0000100";
    variable vec : std_logic_vector(3 downto 0);
    variable total : natural;
    procedure drive(inputs : std_logic_vector(3 downto 0)) is
    begin
      a <= inputs(3); b <= inputs(2); c <= inputs(1); d <= inputs(0);
    end;
    procedure hazard23(before_edge, after_edge : std_logic_vector(3 downto 0)) is
    begin
      drive(before_edge);
      wait for 5 ns;
      assert f='1' and fixed='1' severity failure;
      drive(after_edge);
      wait for 2500 ps;
      assert f='0' and fixed='1' report "Riesgo en Boole 23" severity failure;
      wait for 1 ns;
      assert f='1' and fixed='1' severity failure;
    end;
  begin
    qb_test: for i in 0 to 15 loop
      vec := bits(i,4);
      drive(vec);
      ena <= '0'; wait for 5 ns;
      assert f2a=wa(i/2) and f2b=wb(i) and f2c=wc(i) and f2d=wd(i)
        report "Boole 2" severity failure;
      assert f=fixed and f22c=f22safe
        report "Los consensos deben conservar la tabla original" severity failure;
      assert dec=bits(2**(i/4),4) and dec_e="0000" severity failure;
      ena <= '1'; wait for 1 ns;
      assert dec_e=dec report "Decodificador 4" severity failure;
      total := 0;
      for k in 1 to 3 loop
        if vec(k)='1' then total := total+1; end if;
      end loop;
      assert (co & sm)=bits(total,2) report "Multiplexor 17" severity failure;
    end loop;
    drive("0000"); wait for 5 ns;
    assert f22a='0' and f22b='1' severity failure;
    a <= '1'; wait for 1500 ps;
    assert f22a='1' report "Pulso alto en 22a" severity failure;
    wait for 3 ns;
    assert f22a='0' severity failure;
    a <= '0'; wait for 1500 ps;
    assert f22b='0' report "Pulso bajo en 22b" severity failure;
    wait for 1 ns;
    assert f22b='1' severity failure;

    -- Traza del enunciado 22c: A=0 enmascara las otras dos ramas.
    drive("0000"); wait for 3 ns; assert f22c='1' severity failure;
    drive("0010"); wait for 2 ns; assert f22c='1' severity failure;
    drive("0110"); wait for 2 ns; assert f22c='1' severity failure;
    drive("0100"); wait for 2 ns; assert f22c='1' severity failure;
    drive("0101"); wait for 3 ns; assert f22c='1' severity failure;
    drive("0100"); wait for 3 ns; assert f22c='1' severity failure;
    drive("1111"); wait for 5 ns;
    assert f22c='1' and f22safe='1' severity failure;
    b <= '0'; wait for 2500 ps;
    assert f22c='0' and f22safe='1' report "Riesgo en 22c" severity failure;
    wait for 1 ns;
    assert f22c='1' and f22safe='1' severity failure;

    hazard23("1011","0011"); -- A baja.
    hazard23("0101","0001"); -- B baja.
    hazard23("1110","1100"); -- C baja.
    hazard23("1111","1101"); -- C baja con D=1.
    for k in x1'range loop
      x <= x1(k); wait for 1 ns;
      assert y1=ey1(k) report "Secuenciales 1" severity failure;
      clk <= '1'; wait for 1 ns; clk <= '0'; wait for 1 ns;
    end loop;
    -- El segundo contador recibio tres unos: parte de 00 tras un uno adicional.
    x <= '1'; wait for 1 ns; clk <= '1'; wait for 1 ns; clk <= '0'; wait for 1 ns;
    assert qb="00" severity failure;
    for k in x2'range loop
      x <= x2(k); wait for 1 ns;
      assert y2=ey2(k) report "Secuenciales 2" severity failure;
      clk <= '1'; wait for 1 ns; clk <= '0'; wait for 1 ns;
    end loop;
    report "OK: Boole 2, 22, 23; Decodificadores 4, 17; Secuenciales 1, 2" severity note;
    finish;
  end process;
end;
