from itertools import product


def build(project):
    _sumador(project)
    _alu(project)


def _sumador(project):
    c = project.circuit('17 Sumador completo')
    c.header('17 · Sumador completo', 'Dos MUX 4 a 1 con A y B como selectores comunes')

    a_pin, b_pin, cin_pin = (120, 170), (120, 200), (120, 270)
    s_pin, cout_pin = (490, 230), (740, 230)
    c.source('A', a_pin, (210, 170))
    c.source('B', b_pin, (210, 200))
    c.comp(0, 'Splitter', (230, 200), facing='west', incoming=2, fanout=2,
           appear='center', spacing=3, bit0=1, bit1=0)
    c.tap('AB', (250, 200), (230, 200), width=2, facing='west')

    c.source('Cin', cin_pin, (150, 270))
    c.wire((150, 270), (180, 270))
    c.comp(1, 'NOT Gate', (210, 270), size=30)
    c.tap('Cneg', (240, 270), (210, 270), facing='west')
    c.tap('Cin', (150, 310), (150, 270), facing='north')

    for x, data, output, label in (
        (420, ('Cin', 'Cneg', 'Cneg', 'Cin'), s_pin, 'S'),
        (670, (0, 'Cin', 'Cin', 1), cout_pin, 'Cout'),
    ):
        c.text('Suma' if label == 'S' else 'Acarreo', (x - 20, 150), size=15)
        c.comp(2, 'Multiplexer', (x, 230), select=2, size=40, enable=False)
        for i, datum in enumerate(data):
            pin_y = 210 + i * 10
            y = (180, 210, 250, 280)[i]
            turn_x = x - (60 if i in (0, 3) else 80)
            start = (x - 100, y)
            path = [(turn_x, y), (turn_x, pin_y), (x - 40, pin_y)]
            if isinstance(datum, int):
                c.const(datum, start)
                c.wire(start, *path)
            else:
                c.tap(datum, start, *path)
        c.tap('AB', (x - 20, 290), (x - 20, 250), width=2, facing='north')
        c.wire((x, 230), output)
        c.pin(label, output, output=True)

    c.text('El selector AB lee, en orden, las entradas 0, 1, 2 y 3.', (390, 360))
    c.text('Prueba  A=1, B=1, Cin=0 da S=0 y Cout=1.', (390, 385))
    c.appearance(
        [(a_pin, (-70, -20)), (b_pin, (-70, 0)), (cin_pin, (-70, 20))],
        [(s_pin, (70, -10)), (cout_pin, (70, 10))],
    )
    c.vector('A B Cin S Cout', [
        (a, b, cin, (a + b + cin) % 2, (a + b + cin) // 2)
        for a, b, cin in product(range(2), repeat=3)
    ])


def _alu(project):
    c = project.circuit('18 ALU de un bit')
    c.header('18 · ALU de un bit', '00 AND    ·    01 OR    ·    10 NOT A    ·    11 SUMA')

    c.text('Decodificador 2 a 4', (205, 145), size=15)
    c.pin('Op', (100, 250), width=2)
    c.wire((100, 250), (200, 250))
    c.comp(2, 'Decoder', (200, 250), select=2, enable=False, tristate=False)
    for i, x, y in ((0, 250, 170), (1, 270, 200), (3, 260, 260)):
        output_y = 210 + 10 * i
        c.tap(f'E{i}', (290, y), (x, y), (x, output_y), (220, output_y), facing='west')
    c.tap('E2', (290, 230), (220, 230), facing='west')

    c.text('Operandos y acarreo de entrada', (185, 305), size=15)
    for signal, name, y in (('A', 'DatoA', 330), ('B', 'DatoB', 350), ('Cin', 'Entrada', 370)):
        c.source(signal, (90, y), (140, y))
        c.tap(name, (140, y), facing='west')

    c.comp(None, '17 Sumador completo', (240, 430), facing='east')
    for y, name in ((410, 'DatoA'), (430, 'DatoB'), (450, 'Entrada')):
        c.tap(name, (140, y), (170, y))
    c.tap('Suma', (340, 420), (310, 420), facing='west')
    c.tap('Acarreo', (340, 440), (310, 440), facing='west')
    c.text('Sumador del punto 17', (240, 490), size=14)

    for i, label, operation in ((0, 'AND', 'AND Gate'), (1, 'OR', 'OR Gate'), (2, 'NOT A', 'NOT Gate')):
        y = 170 + 60 * i
        c.text(label, (436, y - 29), size=14)
        gate_attrs = {'size': 30, 'inputs': 2} if i < 2 else {'size': 30}
        c.comp(1, operation, (450, y), **gate_attrs)
        if i < 2:
            c.tap('DatoA', (390, y - 10), (420, y - 10))
            c.tap('DatoB', (390, y + 10), (420, y + 10))
        else:
            c.tap('DatoA', (390, y), (420, y))
        c.wire((450, y), (470, y), (470, y + 10), (530, y + 10))

    c.tap('Suma', (490, 360), (530, 360))
    for i, y in enumerate((190, 250, 310, 370)):
        c.comp(1, 'AND Gate', (560, y), size=30, inputs=2)
        c.tap(f'E{i}', (490, y + 10), (530, y + 10))

    c.comp(1, 'OR Gate', (690, 280), size=50, inputs=4)
    for start_y, turn_x, end_y in ((190, 620, 260), (250, 600, 270),
                                  (310, 600, 290), (370, 620, 300)):
        c.wire((560, start_y), (turn_x, start_y), (turn_x, end_y), (640, end_y))
    c.wire((690, 280), (740, 280))
    c.pin('Y', (740, 280), output=True)

    c.comp(1, 'AND Gate', (560, 450), size=30, inputs=2)
    c.tap('Acarreo', (490, 440), (530, 440))
    c.tap('E3', (490, 460), (530, 460))
    c.wire((560, 450), (740, 450))
    c.pin('Cout', (740, 450), output=True)
    c.text('Cout indica el acarreo en SUMA.', (630, 482))

    rows = []
    for op, a, b, cin in product(range(4), range(2), range(2), range(2)):
        total = a + b + cin
        y = (a & b, a | b, 1 - a, total % 2)[op]
        rows.append((f'{op:02b}', a, b, cin, y, total // 2 if op == 3 else 0))
    c.vector('Op[2] A B Cin Y Cout', rows)
