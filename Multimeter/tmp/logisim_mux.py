from itertools import product


def _mux(c, at, select_bits):
    c.comp(2, 'Multiplexer', at, facing='east', size=40,
           select=select_bits, enable='false')


def _spread_source(c, mux_x, mux_y, channels, index, label=None, constant=None, tunnel=None):
    input_y = mux_y + (index-channels//2)*10
    source_y = mux_y + (index-channels//2)*30
    bend_x = mux_x-60-20*min(index, channels-1-index)
    start = (150, source_y)
    path = ((mux_x-40, input_y),) if input_y == source_y else (
        (bend_x, source_y), (bend_x, input_y), (mux_x-40, input_y)
    )
    if label is not None:
        c.source(label, start, *path)
    elif tunnel is not None:
        c.tap(tunnel, start, *path)
    else:
        c.const(constant, start)
        c.wire(start, *path)


def _gate_level(c):
    c.header('12  Multiplexor 4 a 1', 'Cuatro AND, una OR y dos NOT. S1S0 elige el dato que llega a Y.')
    for i, y in enumerate((160, 240, 320, 400)):
        c.source(f'I{i}', (120, y-20), (410, y-20))
        selects = ('S1' if i & 2 else 'S1_N', 'S0' if i & 1 else 'S0_N')
        c.tap(selects[0], (320, y), (410, y))
        c.tap(selects[1], (320, y+20), (410, y+20))
        c.comp(1, 'AND Gate', (460, y), size=50, inputs=3)
        route_x = (580, 540, 540, 580)[i]
        input_y = (260, 270, 290, 300)[i]
        c.wire((460, y), (route_x, y), (route_x, input_y), (600, input_y))
    c.comp(1, 'OR Gate', (650, 280), size=50, inputs=4)
    c.wire((650, 280), (720, 280))
    c.pin('Y', (720, 280), output=True)

    for x, label in ((120, 'S1'), (430, 'S0')):
        c.source(label, (x, 480), (x+80, 480), (x+160, 480))
        c.tap(label, (x+160, 480), facing='west')
        c.wire((x+80, 480), (x+80, 520), (x+120, 520))
        c.comp(1, 'NOT Gate', (x+150, 520), size=30)
        c.tap(label+'_N', (x+190, 520), (x+150, 520), facing='west')

    c.text('Cronograma de ejemplo   I0=0, I1=1, I2=1, I3=0', (390, 570), size=15)
    traces = (
        'S1S0    00       01       11       10      ',
        'S1   __________________┌──────────────────',
        'S0   _________┌──────────────────┐________',
        'Y    _________┌────────┐_________┌─────────',
    )
    for y, trace in enumerate(traces, start=0):
        c.comp(7, 'Text', (390, 596+18*y), text=trace, font='Monospaced plain 14', halign='center')
    c.vector('I0 I1 I2 I3 S1 S0 Y', [(*d, s1, s0, d[2*s1+s0])
            for d in product((0, 1), repeat=4) for s1, s0 in product((0, 1), repeat=2)])


def _hierarchical_mux(c):
    c.header('13  Multiplexor 8 a 1', 'S1S0 elige dentro de cada grupo. S2 elige cuál de los dos grupos sale.')
    for group, y in enumerate((220, 440)):
        _mux(c, (420, y), 2)
        for i in range(4):
            _spread_source(c, 420, y, 4, i, label=f'I{4*group+i}')
        c.tap('S1S0', (310, y+80), (400, y+80), (400, y+20), width=2)
        select_input_y = (320, 340)[group]
        c.wire((420, y), (510, y), (510, select_input_y), (610, select_input_y))
    _mux(c, (640, 330), 1)
    c.source('S2', (560, 390), (620, 390), (620, 350))
    c.pin('S1S0', (150, 530), width=2)
    c.tap('S1S0', (300, 530), (150, 530), width=2, facing='west')
    c.pin('Y', (720, 330), output=True)
    c.wire((640, 330), (720, 330))
    c.vector('I0 I1 I2 I3 I4 I5 I6 I7 S2 S1S0[2] Y', [
        ' '.join(map(str, (*data, sel >> 2, f'{sel & 3:02b}', data[sel])))
        for data in product((0, 1), repeat=8) for sel in range(8)
    ])


def _function3(c):
    c.header('15  Función de tres variables', 'F = Σm(1, 3, 6, 7) · AB selecciona una entrada. C es el dato libre.')
    _mux(c, (440, 240), 2)
    for i, datum in enumerate(('C', 'C', 0, 1)):
        if datum == 'C':
            _spread_source(c, 440, 240, 4, i, tunnel='C')
        else:
            _spread_source(c, 440, 240, 4, i, constant=datum)
    c.pin('AB', (150, 340), width=2)
    c.wire((150, 340), (420, 340), (420, 260))
    c.source('C', (150, 400), (210, 400))
    c.tap('C', (250, 400), (210, 400), facing='west')
    c.pin('F', (580, 240), output=True)
    c.wire((440, 240), (580, 240))
    c.text('I0 = C    I1 = C    I2 = 0    I3 = 1', (390, 460), size=16)
    c.vector('AB[2] C F', [f'{m // 2:02b} {m % 2} {int(m in (1, 3, 6, 7))}' for m in range(8)])


def _function4(c):
    c.header('16  Función de cuatro variables', 'F = Σm(4, 5, 6, 7, 10, 14) · ABC selecciona una entrada.')
    _mux(c, (460, 290), 3)
    for i, datum in enumerate((0, 0, 1, 1, 0, 'D_N', 0, 'D_N')):
        if datum == 'D_N':
            _spread_source(c, 460, 290, 8, i, tunnel='D_N')
        else:
            _spread_source(c, 460, 290, 8, i, constant=datum)
    c.pin('ABC', (150, 420), width=3)
    c.wire((150, 420), (440, 420), (440, 330))
    c.source('D', (150, 470), (230, 470))
    c.comp(1, 'NOT Gate', (260, 470), size=30)
    c.tap('D_N', (310, 470), (260, 470), facing='west')
    c.pin('F', (610, 290), output=True)
    c.wire((460, 290), (610, 290))
    c.text('I0…I7 = (0, 0, 1, 1, 0, D′, 0, D′)', (390, 520), size=16)
    c.vector('ABC[3] D F', [f'{m // 2:03b} {m % 2} {int(m in (4, 5, 6, 7, 10, 14))}' for m in range(16)])


def build(project):
    _gate_level(project.circuit('12 MUX 4 a 1'))
    _hierarchical_mux(project.circuit('13 MUX 8 a 1'))
    _function3(project.circuit('15 Funcion de tres variables'))
    _function4(project.circuit('16 Funcion de cuatro variables'))
