library ieee;
use ieee.std_logic_1164.all;

entity biestables_cronogramas is
  port (done : out std_logic := '0');
end entity;

architecture sim of biestables_cronogramas is
  signal ra, sa, rb, sb : std_logic := '0';
  signal qa, qbx : std_logic := '1';
  signal qan, qb, qbnx : std_logic := '0';
  signal qbn : std_logic := '1';
  signal rm_ctl, sm_ctl, clk_ms : std_logic := '0';
  signal ml1, ml2, sl1, sl2 : std_logic := '0';
  signal mln1, mln2, sln1, sln2 : std_logic := '1';
  signal dda, ca, ddb, cb : std_logic := '0';
  signal qia, qda, qdb : std_logic := 'U';
  signal finished_a, finished_b, finished_ms, finished_d : std_logic := '0';

  type index_list is array (natural range <>) of integer;

  function trace_bit(
      initial : std_logic; changes : index_list; sample : integer) return std_logic is
    variable result : std_logic := initial;
  begin
    for i in changes'range loop
      if changes(i) <= sample then result := not result; end if;
    end loop;
    return result;
  end function;
begin
  done <= finished_a and finished_b and finished_ms and finished_d;

  -- Ejercicios 2 y 3. Latches NOR con demoras inerciales.
  qa  <= ra nor qan after 1 ns;
  qan <= sa nor qa  after 2 ns;
  qb  <= rb nor qbn after 1 ns;
  qbn <= sb nor qb  after 2 ns;
  qbx <= rb nor qbnx after 2 ns;
  qbnx <= sb nor qbx after 1 ns;

  ra <= '0', '1' after 2 ns, '0' after 6 ns, '1' after 14 ns, '0' after 18 ns;
  sa <= '0', '1' after 8 ns, '0' after 12 ns;
  rb <= '0', '1' after 8 ns, '0' after 12 ns, '1' after 21 ns,
        '0' after 33 ns, '1' after 42 ns, '0' after 46 ns;
  sb <= '0', '1' after 3 ns, '0' after 16 ns, '1' after 25 ns,
        '0' after 29 ns, '1' after 38 ns, '0' after 46 ns;

  separated_pulses: process
  begin
    wait for 0.5 ns;
    for k in 0 to 20 loop
      assert qa = trace_bit('1', (3, 11, 15), k)
         and qan = trace_bit('0', (5, 10, 17), k)
        report "RS: pulsos separados" severity failure;
      wait for 1 ns;
    end loop;
    finished_a <= '1';
    wait;
  end process;

  overlapping_pulses: process
  begin
    wait for 0.5 ns;
    for k in 0 to 51 loop
      assert qb = trace_bit('0', (6, 9, 13, 22, 41, 43, 47), k)
         and qbn = trace_bit('1', (5, 24, 27, 31, 40), k)
        report "RS: pulsos superpuestos" severity failure;
      wait for 1 ns;
    end loop;
    assert qb='1' and qbx='0'
      report "RS: resultados opuestos con retardos opuestos" severity failure;
    finished_b <= '1';
    wait;
  end process;

  -- Ejercicio 12. Dos realizaciones del mismo circuito, con retardos
  -- opuestos en las NOR del maestro, reproducen dos resultados posibles.
  ml1  <= (rm_ctl and clk_ms) nor mln1 after 1 ns;
  mln1 <= (sm_ctl and clk_ms) nor ml1  after 2 ns;
  ml2  <= (rm_ctl and clk_ms) nor mln2 after 2 ns;
  mln2 <= (sm_ctl and clk_ms) nor ml2  after 1 ns;
  sl1  <= (mln1 and not clk_ms) nor sln1 after 1 ns;
  sln1 <= (ml1 and not clk_ms) nor sl1  after 2 ns;
  sl2  <= (mln2 and not clk_ms) nor sln2 after 1 ns;
  sln2 <= (ml2 and not clk_ms) nor sl2  after 2 ns;
  clk_ms <= '0', '1' after 1 ns, '0' after 9 ns;
  rm_ctl <= '1';
  sm_ctl <= '0', '1' after 4 ns;
  simultaneous_release: process
  begin
    wait for 8 ns;
    assert ml1='0' and mln1='0' and ml2='0' and mln2='0'
      report "RS maestro: ambas salidas en cero antes del flanco" severity failure;
    wait for 9 ns;
    assert sl1='1' and sln1='0' and sl2='0' and sln2='1'
      report "RS esclavo: resultados posibles al retirar 11" severity failure;
    finished_ms <= '1';
    wait;
  end process;

  -- Ejercicio 9a. Dos latches D con enables opuestos.
  dda <= '0', '1' after 130 ps, '0' after 650 ps, '1' after 1360 ps,
         '0' after 1500 ps, '1' after 2080 ps, '0' after 2790 ps,
         '1' after 4360 ps, '0' after 5790 ps;
  ca <= '0', '1' after 360 ps, '0' after 1080 ps, '1' after 1790 ps,
        '0' after 2510 ps, '1' after 3220 ps, '0' after 3930 ps,
        '1' after 4640 ps, '0' after 5360 ps, '1' after 6070 ps;
  master_d: process(dda, ca)
  begin
    if ca='0' then qia <= dda; end if;
  end process;
  slave_d: process(qia, ca)
  begin
    if ca='1' then qda <= qia; end if;
  end process;

  -- Ejercicio 9b. El modelo marca X cuando se viola la ventana.
  ddb <= '0', '1' after 80 ps, '0' after 660 ps, '1' after 1360 ps,
         '0' after 1510 ps, '1' after 2080 ps, '0' after 2800 ps,
         '1' after 4570 ps, '0' after 5800 ps;
  cb <= '0', '1' after 360 ps, '0' after 1080 ps, '1' after 1790 ps,
        '0' after 2510 ps, '1' after 3230 ps, '0' after 3940 ps,
        '1' after 4650 ps, '0' after 5370 ps, '1' after 6090 ps;
  timed_d: process
  begin
    wait until rising_edge(cb);
    if ddb'last_event < 240 ps then qdb <= 'X'; else qdb <= ddb; end if;
    wait on ddb for 190 ps;
    if ddb'event then qdb <= 'X'; end if;
  end process;
  d_edges: process
    constant gold_a : std_logic_vector(0 to 4) := "10010";
    constant gold_b : std_logic_vector(0 to 4) := "100X0";
  begin
    for k in gold_a'range loop
      wait until rising_edge(ca);
      wait for 210 ps;
      assert qda = gold_a(k) and qdb = gold_b(k)
        report "D maestro/esclavo: captura o ventana incorrecta" severity failure;
    end loop;
    finished_d <= '1';
    wait;
  end process;
end architecture;

library ieee;
use ieee.std_logic_1164.all;
library std;
use std.env.all;

entity tb_biestables is end;
architecture sim of tb_biestables is
  signal r,s,enable,dl,clk,preset,clr,te,ti,j,k,t : std_logic := '0';
  signal q,qn, nq,nqn,eq,eqn,ldq,ldn,m,mn,fq,fqn : std_logic := '0';
  signal rs_m,rs_mn,rs_q,rs_qn,jm,jmn,jq,jqn : std_logic := '0';
  signal ps,pr,ss,sr,qj,qt,qte,scan_q : std_logic := '0';
  signal rs_s,rs_r,j_s,j_r : std_logic;
  signal checked_chronos : std_logic;
  signal erq : std_logic := '0';
  signal erqn : std_logic := '1';
begin
  u_chronograms: entity work.biestables_cronogramas port map(checked_chronos);
  q  <= r nor qn after 1 ns;
  qn <= s nor q  after 2 ns;
  nq  <= (not s) nand nqn after 1 ns;
  nqn <= (not r) nand nq  after 2 ns;
  erq  <= ((enable and r) nor erqn) after 1 ns;
  erqn <= ((enable and s) nor erq) after 2 ns;
  eq  <= ((not (enable and s)) nand eqn) after 1 ns;
  eqn <= ((not (enable and r)) nand eq)  after 2 ns;
  ldq <= ((enable and (not dl)) nor ldn) after 1 ns;
  ldn <= ((enable and dl) nor ldq)       after 2 ns;

  ps <= preset or ((not clr) and (not clk) and dl);
  pr <= clr or ((not preset) and (not clk) and (not dl));
  m  <= pr nor mn after 1 ns;
  mn <= ps nor m  after 2 ns;
  ss <= preset or ((not clr) and clk and m);
  sr <= clr or ((not preset) and clk and (not m));
  fq  <= sr nor fqn after 1 ns;
  fqn <= ss nor fq  after 2 ns;

  rs_s <= (clk and s) or preset;
  rs_r <= (clk and r) or clr;
  rs_m  <= rs_r nor rs_mn after 1 ns;
  rs_mn <= rs_s nor rs_m after 2 ns;
  rs_q  <= ((rs_mn and (not clk)) nor rs_qn) after 1 ns;
  rs_qn <= ((rs_m and (not clk)) nor rs_q) after 2 ns;

  j_s <= (clk and j and jqn) or preset;
  j_r <= (clk and k and jq) or clr;
  jm  <= j_r nor jmn after 1 ns;
  jmn <= j_s nor jm after 2 ns;
  jq  <= (((not clk) and jmn) nor jqn) after 1 ns;
  jqn <= (((not clk) and jm) nor jq) after 2 ns;

  edge_models: process(clk)
  begin
    if rising_edge(clk) then
      qj <= (j and (not qj)) or ((not k) and qj);
      qt <= qt xor t;
      qte <= qte xor (t and enable);
      scan_q <= (dl and (not te)) or (ti and te);
    end if;
  end process;

  stimulus: process
    procedure level(constant value : std_logic) is
    begin
      clk <= value;
      wait for 12 ns;
    end;
  begin
    r <= '1'; enable <= '1'; clr <= '1'; wait for 8 ns;
    assert q='0' and qn='1' and nq='0' and eq='0' and fq='0' severity failure;
    r <= '0'; clr <= '0'; wait for 6 ns;
    s <= '1'; wait for 1.5 ns;
    assert q='0' and qn='1' report "Retardo NOR inferior" severity failure;
    wait for 1 ns;
    assert q='0' and qn='0' severity failure;
    wait for 1 ns;
    assert q='1' and qn='0' and nq='1' and eq='1' severity failure;
    r <= '1'; wait for 5 ns;
    assert q='0' and qn='0' and nq='1' and nqn='1' severity failure;
    r <= '0'; wait for 5 ns;
    assert q='1' and qn='0' severity failure;
    r <= '1'; wait for 5 ns; s <= '0'; wait for 5 ns;
    assert q='0' and qn='1' severity failure;
    s <= '1'; wait for 5 ns;
    r <= '0'; s <= '0'; wait for 5 ns;
    assert q='1' and qn='0' report "Liberacion simultanea con retardos distintos" severity failure;
    s <= '1'; wait for 6 ns; s <= '0'; wait for 6 ns;
    enable <= '0'; r <= '1'; wait for 6 ns;
    assert eq='1' and erq='1' severity failure;
    enable <= '1'; dl <= '1'; wait for 6 ns;
    assert eq='0' and erq='0' and ldq='1' severity failure;
    r <= '0'; enable <= '0'; dl <= '0'; wait for 6 ns;
    assert ldq='1' severity failure;

    preset <= '1'; wait for 8 ns;
    assert fq='1' report "Preset asincrono" severity failure;
    preset <= '0'; clr <= '1'; wait for 8 ns;
    assert fq='0' report "Reset asincrono" severity failure;
    clr <= '0'; dl <= '1'; j <= '0'; k <= '1'; r <= '1'; wait for 6 ns;
    level('1'); level('0');
    assert fq='1' and scan_q='1' and rs_q='0' and jq='0' and qj='0' severity failure;
    r <= '0'; s <= '1'; j <= '1'; k <= '0'; t <= '1'; te <= '1';
    wait for 6 ns;
    level('1');
    assert qj='1' and qt='1' and qte='0' and scan_q='0' severity failure;
    level('0');
    assert rs_q='1' and jq='1' severity failure;
    s <= '0'; k <= '1'; enable <= '1'; wait for 6 ns;
    level('1');
    assert qj='0' and qt='0' and qte='1' severity failure;
    level('0');
    assert jq='0' severity failure;
    level('1');
    assert qj='1' and qt='1' and qte='0' severity failure;
    level('0');
    assert jq='1' severity failure;
    assert checked_chronos='1' report "Cronogramas pendientes" severity failure;
    report "OK: Biestables 2, 3 y 6-15 (modelo digital)" severity note;
    finish;
  end process;
end;