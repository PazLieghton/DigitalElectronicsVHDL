library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
library std;
use std.env.all;

entity tb_practica is end;
architecture sim of tb_practica is
  signal a,b,sum,diff,r4,q4 : std_logic_vector(3 downto 0) := (others=>'0');
  signal a1,b1,ci,s_r,fs,fc,sc,dc,m1 : std_logic := '0';
  signal m4 : std_logic_vector(3 downto 0);
  signal sh : std_logic_vector(2 downto 0) := (others=>'0');
  signal bin,bout : std_logic_vector(7 downto 0) := (others=>'0');
  signal clk,arst,rst,en,d,q,x,y : std_logic := '0';
  signal q2 : std_logic_vector(1 downto 0);
  signal r5,q5,q5reg : std_logic_vector(4 downto 0) := (others=>'0');
  signal q4reg : std_logic_vector(3 downto 0);
  signal a_single,b_single,sum_single,diff_single,reg_single,count_single :
    std_logic_vector(0 downto 0);
  signal sc_single,dc_single : std_logic;
  constant trace : std_logic_vector(0 to 6) := "1001001";
  constant detect : std_logic_vector(0 to 6) := "0001001";

  function bits(n : natural; size : positive) return std_logic_vector is
  begin
    return std_logic_vector(to_unsigned(n,size));
  end;
  function bitof(value : boolean) return std_logic is
  begin
    if value then return '1'; else return '0'; end if;
  end;

  function valid_input(data : std_logic_vector) return boolean is
  begin
    for i in data'low to data'high-2 loop
      if data(i+2 downto i)="111" then return false; end if;
    end loop;
    return true;
  end;
begin
  u1: entity work.fa port map(a1,b1,ci,fs,fc);
  u2: entity work.add_n generic map(4) port map(a,b,ci,sum,sc);
  u3: entity work.addsub_n generic map(4) port map(a,b,s_r,diff,dc);
  u4: entity work.mux1 port map(a1,b1,s_r,m1);
  u5: entity work.mux4 port map(a,b,s_r,m4);
  u6: entity work.barrel8 port map(bin,sh,bout);
  u7: entity work.dff port map(clk,arst,rst,d,q);
  u8: entity work.reg4 port map(clk,rst,en,r4,q4reg);
  u9: entity work.reg_n generic map(5) port map(clk,rst,en,r5,q5reg);
  u10: entity work.count2 port map(clk,rst,q2);
  u11: entity work.count4 port map(clk,rst,q4);
  u12: entity work.detect1001 port map(clk,rst,x,y);
  u13: entity work.count_n generic map(5) port map(clk,rst,q5);
  a_single(0) <= a1;
  b_single(0) <= b1;
  u2_single: entity work.add_n generic map(1)
    port map(a_single,b_single,ci,sum_single,sc_single);
  u3_single: entity work.addsub_n generic map(1)
    port map(a_single,b_single,s_r,diff_single,dc_single);
  u9_single: entity work.reg_n generic map(1)
    port map(clk,rst,en,a_single,reg_single);
  u13_single: entity work.count_n generic map(1)
    port map(clk,rst,count_single);

  stimulus: process
    procedure tick is
    begin
      wait for 5 ns; clk <= '1';
      wait for 5 ns; clk <= '0';
      wait for 1 ns;
    end;
    variable want : natural;
    variable data : std_logic_vector(7 downto 0);
    variable checked : natural := 0;
  begin
    for i in 0 to 1 loop
      for j in 0 to 1 loop
        for k in 0 to 1 loop
          a1 <= bitof(i=1); b1 <= bitof(j=1); ci <= bitof(k=1);
          s_r <= bitof(k=1);
          wait for 1 ns;
          assert (fc & fs)=bits(i+j+k,2) report "Full adder" severity failure;
          assert (sc_single & sum_single)=bits(i+j+k,2)
            report "Sumador N=1" severity failure;
          if k=0 then
            assert m1=a1 severity failure;
            want := i+j;
          else
            assert m1=b1 severity failure;
            want := i+2-j;
          end if;
          assert (dc_single & diff_single)=bits(want,2)
            report "Sumador-restador N=1" severity failure;
        end loop;
      end loop;
    end loop;
    for i in 0 to 15 loop
      for j in 0 to 15 loop
        for k in 0 to 1 loop
          a <= bits(i,4); b <= bits(j,4); ci <= bitof(k=1);
          s_r <= bitof(k=1);
          wait for 1 ns;
          assert (sc & sum)=bits(i+j+k,5) report "Sumador" severity failure;
          if k=0 then
            want := i+j;
            assert m4=a severity failure;
          else
            want := (i+16-j);
            assert m4=b severity failure;
          end if;
          assert (dc & diff)=bits(want,5) report "Sumador-restador" severity failure;
        end loop;
      end loop;
    end loop;
    for i in 0 to 255 loop
      for k in 0 to 7 loop
        bin <= bits(i,8); sh <= bits(k,3);
        wait for 1 ns;
        assert bout=bits(i/(2**k),8) report "Barrel shifter" severity failure;
      end loop;
    end loop;
    rst <= '1'; tick;
    assert (q2 & q4 & q5)="00000000000" severity failure;
    assert q='0' and q4reg="0000" and q5reg="00000" and y='0' severity failure;
    rst <= '0'; d <= '1'; r4 <= "1010"; r5 <= "11001"; en <= '1'; tick;
    assert q='1' and q4reg="1010" and q5reg="11001" severity failure;
    assert reg_single="1" report "Registro N=1 captura" severity failure;
    en <= '0'; a1 <= '0'; r4 <= "0011"; r5 <= "00100"; tick;
    assert q='1' and q4reg="1010" and q5reg="11001" and reg_single="1"
      report "Retencion sin habilitacion" severity failure;
    arst <= '1'; wait for 2 ns;
    assert q='0' report "Reset asincrono" severity failure;
    arst <= '0'; tick;
    assert q='1' severity failure;
    rst <= '1'; en <= '1'; a1 <= '1'; wait for 2 ns;
    assert q='1' report "Reset sincrono antes del flanco" severity failure;
    assert q4reg="1010" and q5reg="11001" and reg_single="1"
      report "Los registros conservan el valor antes del flanco" severity failure;
    tick;
    assert q='0' and q4reg="0000" and q5reg="00000" and reg_single="0"
      report "El reset de registro tiene prioridad sobre en" severity failure;
    assert (q2 & q4 & q5)="00000000000" severity failure;
    rst <= '0';
    for k in 1 to 32 loop
      if k<=trace'length then x <= trace(k-1);
      else x <= '0';
      end if;
      tick;
      assert q2=bits(k mod 4,2) report "Contador de 2" severity failure;
      assert q4=bits(k mod 16,4) report "Contador de 4" severity failure;
      assert q5=bits(k mod 32,5) report "Contador de 5" severity failure;
      assert count_single=bits(k mod 2,1) report "Contador N=1" severity failure;
      if k<=detect'length then
        assert y=detect(k-1) report "Detector 1001" severity failure;
      else
        assert y='0' severity failure;
      end if;
    end loop;
    for n in 0 to 255 loop
      data := bits(n,8);
      if valid_input(data) then
        checked := checked+1;
        rst <= '1'; tick;
        assert y='0' report "Reset del detector" severity failure;
        rst <= '0';
        for i in data'high downto data'low loop
          x <= data(i); tick;
          if i <= data'high-3 then
            assert y=bitof(data(i+3 downto i)="1001")
              report "Detector 1001, flujo " & to_hstring(data) &
                     ", posicion " & integer'image(i)
              severity failure;
          else
            assert y='0' report "Detector antes de los 4 bits" severity failure;
          end if;
        end loop;
      end if;
    end loop;
    assert checked=149 report "Cantidad de secuencias legales de 8 bits" severity failure;
    report "Detector: " & integer'image(checked) &
           " secuencias legales de 8 bits verificadas" severity note;
    report "OK: verificados los ejercicios 1-13 de VHDL" severity note;
    finish;
  end process;
end;
