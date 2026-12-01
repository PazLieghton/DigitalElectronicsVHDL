library ieee;
use ieee.std_logic_1164.all;
use std.env.finish;

entity tb_ejemplos is end entity;

architecture sim of tb_ejemplos is
  signal c, j, k, t, e, si, rst, load : std_logic := '0';
  signal fast_jk, slow_jk, t_d, te_d, t_jk, te_jk : std_logic := '0';
  signal r_p, r_s, r_sync, r_async, a, shift_sync, shift_async : std_logic_vector(3 downto 0) := "0000";
  signal u, d_scan, d_normal, te, ti, q_scan : std_logic := '0';
  signal pre, clr, d_force, m, mn, q_force, qn, hm, hs : std_logic := '0';
begin
  u <= t and e;
  d_scan <= (d_normal and not te) or (ti and te);
  hm <= not c and (pre nor clr);
  hs <= c and (pre nor clr);
  m <= ((clr or (hm and not d_force)) nor mn) after 1 ns;
  mn <= ((pre or (hm and d_force)) nor m) after 2 ns;
  q_force <= ((clr or (hs and not m)) nor qn) after 1 ns;
  qn <= ((pre or (hs and m)) nor q_force) after 2 ns;
  shift_sync <= r_sync(2 downto 0) & si;
  shift_async <= r_async(2 downto 0) & si;

  process (c)
  begin
    if rising_edge(c) then
      fast_jk <= (j and not fast_jk) or (not k and fast_jk);
      t_d <= t_d xor t;
      te_d <= te_d xor u;
      t_jk <= (t and not t_jk) or (not t and t_jk);
      te_jk <= (u and not te_jk) or (not u and te_jk);
      q_scan <= d_scan;
      if rst = '1' then
        r_p <= "0000";
        r_s <= "0000";
        r_sync <= "0000";
      else
        r_p <= a;
        r_s <= r_s(2 downto 0) & si;
        if load = '1' then r_sync <= a; else r_sync <= shift_sync; end if;
      end if;
    elsif falling_edge(c) then
      slow_jk <= (j and not slow_jk) or (not k and slow_jk);
    end if;
  end process;

  cells: for i in r_async'range generate
    signal p_i, rst_i : std_logic;
  begin
    p_i <= load and a(i) and not rst;
    rst_i <= rst or (load and not a(i));
    process (c, p_i, rst_i)
    begin
      if rst_i = '1' then r_async(i) <= '0';
      elsif p_i = '1' then r_async(i) <= '1';
      elsif rising_edge(c) then r_async(i) <= shift_async(i);
      end if;
    end process;
  end generate;

  process
    type words is array (1 to 5) of std_logic_vector(3 downto 0);
    constant expected_shift : words := ("0001", "0010", "0101", "1011", "0110");
    constant j_in : std_logic_vector(1 to 5) := "10011";
    constant k_in : std_logic_vector(1 to 5) := "00111";
    constant toggles : std_logic_vector(1 to 5) := "11011";
    constant enable_in : std_logic_vector(1 to 5) := "10110";
    constant expected_jk : std_logic_vector(0 to 5) := "011010";
    constant expected_t : std_logic_vector(1 to 5) := "10010";
    constant expected_enabled : std_logic_vector(1 to 5) := "11100";
  begin
    clr <= '1'; wait for 10 ns;
    assert q_force = '0' severity failure;
    clr <= '0'; pre <= '1'; wait for 10 ns;
    assert c = '0' and q_force = '1' report "preset con C fijo" severity failure;
    pre <= '0'; clr <= '1'; wait for 10 ns;
    assert c = '0' and q_force = '0' report "reset con C fijo" severity failure;
    clr <= '0'; d_force <= '1'; d_normal <= '1'; ti <= '0';
    wait for 10 ns;
    assert q_force = '0' severity failure;
    for pulse in 1 to 5 loop
      j <= j_in(pulse); k <= k_in(pulse); t <= toggles(pulse);
      e <= enable_in(pulse); si <= enable_in(pulse);
      if pulse = 2 then te <= '1'; end if;
      wait for 10 ns;
      c <= '1'; wait for 10 ns;
      assert slow_jk = expected_jk(pulse-1) and fast_jk = expected_jk(pulse)
        report "JK en flanco ascendente" severity failure;
      assert t_d = expected_t(pulse) and te_d = expected_enabled(pulse)
        and t_d = t_jk and te_d = te_jk report "T con y sin enable" severity failure;
      assert r_s = expected_shift(pulse) report "desplazamiento" severity failure;
      if pulse = 1 then assert q_force = '1' and q_scan = '1' severity failure; end if;
      if pulse = 2 then assert q_scan = '0' severity failure; end if;
      c <= '0'; wait for 10 ns;
      assert slow_jk = expected_jk(pulse) report "JK en flanco descendente" severity failure;
    end loop;

    rst <= '1'; wait for 10 ns;
    assert r_async = "0000" and r_s = "0110" severity failure;
    c <= '1'; wait for 10 ns;
    assert r_p = "0000" and r_s = "0000" and r_sync = "0000" severity failure;
    c <= '0'; rst <= '0'; a <= "1010"; load <= '1'; wait for 10 ns;
    assert r_async = "1010" and r_sync = "0000" and r_p = "0000" severity failure;
    c <= '1'; wait for 10 ns;
    assert r_sync = "1010" and r_p = "1010" severity failure;
    c <= '0'; load <= '0'; si <= '1'; wait for 10 ns;
    c <= '1'; wait for 10 ns;
    assert r_sync = "0101" and r_async = "0101" severity failure;
    c <= '0'; load <= '1'; rst <= '1'; wait for 10 ns;
    assert r_async = "0000" and r_sync = "0101" and r_p = "1010" severity failure;
    c <= '1'; wait for 10 ns;
    assert r_p = "0000" and r_sync = "0000" severity failure;
    report "OK: ejemplos y cronogramas de la hoja ampliada" severity note;
    finish;
  end process;
end architecture;
