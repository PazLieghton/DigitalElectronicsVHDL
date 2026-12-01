library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.finish;

entity tb_hoja is end entity;

architecture sim of tb_hoja is
  signal ab, op : unsigned(1 downto 0) := "00";
  signal cin, sum, carry, result, carry_out : std_logic := '0';
  signal e : std_logic_vector(3 downto 0);
  signal a, b : std_logic;
begin
  a <= ab(1);
  b <= ab(0);
  -- Dos MUX 4 a 1 con los mismos selectores y ambos habilitados.
  with ab select sum <= cin when "00"|"11", not cin when "01"|"10", 'X' when others;
  with ab select carry <= '0' when "00", '1' when "11", cin when "01"|"10", 'X' when others;
  e <= std_logic_vector(shift_left(to_unsigned(1, 4), to_integer(op)));
  result <= (e(0) and a and b) or (e(1) and (a or b))
         or (e(2) and not a) or (e(3) and sum);
  carry_out <= e(3) and carry;

  process
    variable expected : std_logic_vector(1 downto 0);
    variable n, bit_in : natural;
  begin
    for i in 0 to 7 loop
      ab <= to_unsigned(i/2, 2);
      bit_in := i mod 2;
      cin <= '1' when bit_in = 1 else '0';
      n := i/4 + (i/2 mod 2) + bit_in;
      expected := std_logic_vector(to_unsigned(n, 2));
      wait for 1 ns;
      assert (carry & sum) = expected report "Sumador de dos MUX" severity failure;
      for code in 0 to 3 loop
        op <= to_unsigned(code, 2);
        wait for 1 ns;
        case code is
          when 0 => assert result = (a and b) and carry_out = '0' severity failure;
          when 1 => assert result = (a or b) and carry_out = '0' severity failure;
          when 2 => assert result = not a and carry_out = '0' severity failure;
          when 3 => assert (carry_out & result) = expected severity failure;
        end case;
      end loop;
    end loop;
    report "OK: puntos 17 (dos MUX) y 18 (ALU)" severity note;
    finish;
  end process;
end architecture;
