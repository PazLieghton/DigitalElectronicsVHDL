from math import atan2, cos, sin
from pathlib import Path

from reportlab.lib.colors import HexColor
from reportlab.lib.pagesizes import A4
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.pdfgen.canvas import Canvas


OUT = Path('output/pdf/05-biestables-10-a-18-explicado.pdf')
W, H = A4
for name, file in [('Text', 'calibri'), ('Bold', 'calibrib'), ('Mono', 'consola')]:
    pdfmetrics.registerFont(TTFont(name, f'C:/Windows/Fonts/{file}.ttf'))
pdf = Canvas(str(OUT), pagesize=A4)
pdf.setTitle('Biestables · Ejercicios 10–18 explicados')

INK = '#172d3c'
MUTED = '#4c616d'
TEAL = '#08685d'
LIGHT = '#c3d5d3'
TINT = '#edf6f3'
WHITE = '#ffffff'
MARGIN = 33
END = W - MARGIN


def text(x, y, value, size=11.3, font='Text', color=INK, align='left'):
    width = pdfmetrics.stringWidth(value, font, size)
    left = x - {'left': 0, 'right': width, 'center': width / 2}[align]
    assert left >= 24 and left + width <= W - 24 and 25 <= y <= H - 18, (x, y, value)
    pdf.setFillColor(HexColor(color))
    pdf.setFont(font, size)
    draw = {'left': pdf.drawString, 'right': pdf.drawRightString, 'center': pdf.drawCentredString}
    draw[align](x, H-y, value)


def paragraph(x, y, value, width, size=11, leading=13.2):
    lines = []
    line = ''
    for word in value.split():
        candidate = f'{line} {word}'.strip()
        if line and pdfmetrics.stringWidth(candidate, 'Text', size) > width:
            lines.append(line)
            line = word
        else:
            line = candidate
    for i, line in enumerate([*lines, line]):
        text(x, y + leading*i, line, size)
    return y + leading*len(lines)


def label(x, y, value, align='left', color=MUTED):
    text(x, y, value, 9.1, 'Bold', color, align)


def eq(x, y, value, size=10.6):
    text(x, y, value, size, 'Mono')


def wire(*points, color=INK, width=.85, dash=None):
    pdf.setStrokeColor(HexColor(color))
    pdf.setLineWidth(width)
    pdf.setDash(dash or [])
    path = pdf.beginPath()
    path.moveTo(points[0][0], H-points[0][1])
    for x, y in points[1:]:
        path.lineTo(x, H-y)
    pdf.drawPath(path)
    pdf.setDash([])


def arrow(*points, color=INK):
    wire(*points, color=color)
    (a, b), (x, y) = points[-2:]
    angle = atan2(y-b, x-a)
    path = pdf.beginPath()
    path.moveTo(x, H-y)
    for offset in (-.54, .54):
        path.lineTo(x-3.6*cos(angle+offset), H-y+3.6*sin(angle+offset))
    path.close()
    pdf.setFillColor(HexColor(color))
    pdf.drawPath(path, stroke=0, fill=1)


def dot(x, y, color=INK):
    pdf.setFillColor(HexColor(color))
    pdf.circle(x, H-y, 1.55, stroke=0, fill=1)


def box(x, y, w, h, value='', size=9.5):
    pdf.setFillColor(HexColor(TINT))
    pdf.setStrokeColor(HexColor(INK))
    pdf.setLineWidth(.8)
    pdf.roundRect(x, H-y-h, w, h, 2, fill=1, stroke=1)
    if value:
        text(x+w/2, y+h/2+size*.31, value, size, 'Bold', align='center')


def rule(y):
    wire((MARGIN, y), (END, y), color=LIGHT, width=.55)


def header(numbers, subtitle):
    text(MARGIN, 49, 'Biestables', 32, 'Bold')
    label(END, 44, f'EJERCICIOS {numbers}', 'right', TEAL)
    text(MARGIN, 67, subtitle, 12.3, color=MUTED)
    text(END, 65, 'C = reloj   ·   ′ indica negación   ·   Q⁺ = próximo estado', 9.5, color=MUTED, align='right')
    wire((MARGIN, 76), (END, 76), color=TEAL, width=1.15)


def heading(number, title, y, x=MARGIN):
    text(x, y, str(number), 11, 'Bold', TEAL)
    text(x+23, y, title, 16, 'Bold')


def footer(page):
    rule(808)
    text(MARGIN, 823, 'Controles activos en 1  ·  Ejemplos verificados en GHDL', 8.9, color=MUTED)
    text(END, 823, f'{page} / 2', 9, 'Bold', MUTED, 'right')
    pdf.showPage()


def table(x, y, widths, rows):
    row_height = 15
    pdf.setFillColor(HexColor(TINT))
    pdf.rect(x, H-y-row_height, sum(widths), row_height, stroke=0, fill=1)
    for i, row in enumerate(rows):
        pos = x
        for width, value in zip(widths, row):
            assert pdfmetrics.stringWidth(value, 'Text', 10.4) < width-5, value
            text(pos+width/2, y+10.8+i*row_height, value, 10.4, 'Bold' if i == 0 else 'Text', align='center')
            pos += width
    wire((x, y+len(rows)*row_height), (x+sum(widths), y+len(rows)*row_height), color=LIGHT)


def nor_pair(x, top, bottom):
    # Upper gate receives reset. Lower gate receives set. Only the dots join wires.
    for y, value in ((top, 'q'), (bottom, 'q′')):
        box(x, y-8, 32, 16, 'NOR', 8.7)
        wire((x+32, y), (x+57, y))
        dot(x+39, y)
        text(x+61, y+3, value, 9.7, 'Bold')
    wire((x+39, top), (x+39, top+9), (x-8, bottom-8), (x-8, bottom-4), (x, bottom-4))
    wire((x+39, bottom), (x+39, bottom-9), (x-8, top+8), (x-8, top+4), (x, top+4))


def force_latch():
    x = 306
    label(x, 141, 'Compuertas de cada latch D')
    text(x, 155, 'X = D en el maestro, X = M en el esclavo.', 10.6)
    for yy, name in ((165, 'P'), (173, 'RST')):
        label(x, yy+3, name)
        wire((x+21, yy), (x+34, yy))
    box(x+34, 161, 32, 16, 'NOR', 8.3)
    wire((x+66, 169), (x+84, 169), (x+84, 165), (x+102, 165))
    label(x+87, 180, 'E')
    wire((x+95, 173), (x+102, 173))
    box(x+102, 161, 34, 16, 'AND', 8.3)
    wire((x+136, 169), (x+151, 169))
    eq(x+156, 172, 'H = E·(P + RST)′', 9.6)
    for y, term, force, pin, offset in ((194, 'X′', 'RST', 'R_g', -4), (225, 'X', 'P', 'S_g', 4)):
        for yy, name in ((y-4, term), (y+4, 'H')):
            text(x+27, yy+3, name, 9.2, align='right')
            wire((x+30, yy), (x+42, yy))
        box(x+42, y-8, 35, 16, 'AND', 8.7)
        wire((x+77, y), (x+88, y), (x+88, y-4), (x+108, y-4))
        text(x+91, y+13, force, 9.2, align='right')
        wire((x+95, y+9), (x+101, y+9), (x+101, y+4), (x+108, y+4))
        box(x+108, y-8, 28, 16, 'OR', 8.7)
        label(x+153, y-6, pin, 'center')
        wire((x+136, y), (x+155, y), (x+155, y+offset), (x+185, y+offset))
    nor_pair(x+185, 194, 225)


def d_master_slave():
    label(MARGIN, 141, 'Maestro y esclavo')
    for x, name in ((65, 'Maestro D'), (190, 'Esclavo D')):
        box(x, 169, 80, 42)
        text(x+40, 194, name, 10.1, 'Bold', align='center')
        label(x+18, 179, 'P', 'center', TEAL)
        label(x+60, 179, 'RST', 'center', TEAL)
        label(x+40, 208, 'E', 'center', TEAL)
    text(33, 194, 'D', 10.5, 'Bold')
    arrow((45, 190), (65, 190))
    label(168, 186, 'M', 'center')
    arrow((145, 190), (190, 190))
    arrow((270, 190), (284, 190))
    text(288, 194, 'Q', 10.5, 'Bold')
    wire((57, 159), (250, 159), color=TEAL)
    label(33, 162, 'RST', color=TEAL)
    for x in (125, 250):
        wire((x, 159), (x, 169), color=TEAL)
    dot(125, 159, TEAL)
    label(33, 151, 'P', color=TEAL)
    wire((46, 148), (208, 148), color=TEAL)
    for x in (83, 208):
        wire((x, 156), (x, 162), color=WHITE, width=3.8)
        wire((x, 148), (x, 169), color=TEAL)
    dot(83, 148, TEAL)
    label(33, 240, 'C', color=TEAL)
    wire((45, 237), (230, 237), (230, 211), color=TEAL)
    wire((105, 237), (105, 228), color=TEAL)
    box(91, 216, 28, 12, 'NOT', 7.6)
    wire((105, 216), (105, 211), color=TEAL)
    dot(105, 237, TEAL)
    label(88, 221, 'C′', 'right', TEAL)


def two_products(x, y, labels, result, q_complement=False):
    for offset, (a, b) in zip((-15, 15), labels):
        p = y+offset
        for dy, pin in ((-4, a), (4, b)):
            label(x+22, p+dy+3, pin, 'right')
            wire((x+26, p+dy), (x+39, p+dy))
        box(x+39, p-9, 36, 18, 'AND', 9)
        bend_y = y + (-4 if offset < 0 else 4)
        wire((x+75, p), (x+90, p), (x+90, bend_y), (x+108, bend_y))
    box(x+108, y-10, 27, 20, 'OR', 9)
    label(x+155, y-4, result, 'center')
    arrow((x+135, y), (x+177, y))
    box(x+177, y-13, 43, 26, 'FF D', 9.4)
    arrow((x+220, y), (x+232, y))
    label(x+236, y+3, 'Q', color=INK)
    if q_complement:
        wire((x+220, y+8), (x+231, y+8))
        label(x+236, y+12, 'Q′', color=INK)
    arrow((x+198, y+24), (x+198, y+13), color=TEAL)
    label(x+198, y+33, '↑C', 'center', TEAL)


def rs_master_slave():
    for x, title in ((65, 'RS maestro'), (198, 'RS esclavo')):
        box(x, 448, 94, 42)
        text(x+50, 473, title, 10.1, 'Bold', align='center')
        for y, pin in ((459, 'S'), (478, 'R')):
            label(x+6, y+3, pin)
        label(x+47, 487, 'E', 'center', TEAL)
    for y, a, m, q in ((459, 'S', 'M', 'Q'), (478, 'R', 'M′', 'Q′')):
        label(33, y+3, a, color=INK)
        arrow((45, y), (65, y))
        arrow((159, y), (198, y))
        label(178, y-4, m, 'center')
        arrow((292, y), (308, y))
        label(312, y+3, q, color=INK)
    for x, value in ((112, 'C'), (245, 'C′')):
        arrow((x, 503), (x, 490), color=TEAL)
        label(x, 513, value, 'center', TEAL)


def chart(x, y, names, signals, falls=False, pitch=13, words=()):
    left = x+61
    count = len(signals[0])
    step = (END-left)/count
    bottom = y+(len(names)-1)*pitch+6
    for i in range(0, count, 4):
        for n, glyph in ((1, '↑'), (3, '↓')) if falls else ((1, '↑'),):
            col = left+(i+n)*step
            wire((col, y-5), (col, bottom), color=LIGHT, width=.52, dash=[1.1, 2.1])
            label(col, y-7, glyph, 'center', TEAL if n == 1 else MUTED)
    for i, (name, signal) in enumerate(zip(names, signals)):
        row = y+pitch*i+4
        text(left-12, row, name, 10.2, 'Bold', align='right')
        points = [(left, row-6*signal[0])]
        for j, value in enumerate(signal):
            if j > 0 and value != signal[j-1]:
                points.append((left+j*step, row-6*value))
            points.append((left+(j+1)*step, row-6*value))
        wire(*points, color=INK if i == 0 else TEAL, width=1.03)
    if words:
        label(left-12, bottom+15, 'Q3…Q0', 'right')
        for i, word in enumerate(words):
            text(left+(4*i+2.35)*step, bottom+15, word, 10.3, 'Mono', align='center')


def traces():
    data = {key: [] for key in ['C', 'J', 'K', 'Q13', 'Q14', 'T', 'E', 'sin E', 'con E', 'SI', 'Q0', 'Q1', 'Q2', 'Q3']}
    low, high, without, enabled, register = 0, 0, 0, 0, 0
    for jk, t, e, si in zip([(1, 0), (0, 0), (0, 1), (1, 1), (1, 1)],
                            [1, 1, 0, 1, 1], [1, 0, 1, 1, 0], [1, 0, 1, 1, 0]):
        j, k = jk
        for tick in range(4):
            if tick == 1:
                high = (j & (1-high)) | ((1-k) & high)
                without ^= t
                enabled ^= t & e
                register = (register*2+si) & 15
            if tick == 3:
                low = (j & (1-low)) | ((1-k) & low)
            vals = [int(tick in (1, 2)), j, k, low, high, t, e, without, enabled, si]
            vals.extend((register >> n) & 1 for n in range(4))
            for key, val in zip(data, vals):
                data[key].append(val)
    assert data['Q13'][3::4] == data['Q14'][1::4] == [1, 1, 0, 1, 0]
    assert data['sin E'][1::4] == [1, 0, 0, 1, 0]
    assert data['con E'][1::4] == [1, 1, 1, 0, 0]
    assert [sum(data[f'Q{n}'][i] << n for n in range(4)) for i in range(1, 20, 4)] == [1, 2, 5, 11, 6]
    return data


waves = traces()


# Page 1
header('10–14', 'Flip-flops D, RS y JK')
heading(10, 'D con preset y reset', 99)
text(MARGIN, 119, 'Con C=0, el maestro sigue a D. En ↑C el maestro se cierra y el esclavo copia M.')
d_master_slave()
force_latch()
text(MARGIN, 255, 'Con C fijo, P/RST=10 fuerza Q=1 y P/RST=01 fuerza Q=0. La combinación 11 es inválida.', 11)
rule(265)

heading(11, 'Flip-flop D de prueba (scan)', 286)
two_products(33, 325, [('D', 'TE′'), ('TI', 'TE')], 'D_FF')
eq(33, 371, 'D_FF = TE′·D + TE·TI', 10.6)
text(33, 384, 'Invertir TE para obtener TE′. Usar el D del 10 con P=RST=0.', 9.6)
text(330, 308, 'TE=0 elige D. TE=1 elige TI.', 11.2, 'Bold')
paragraph(330, 326, 'Con D=1 y TI=0, dos subidas con TE=0 y TE=1 dejan Q en 1 y luego en 0.', 229)
paragraph(330, 359, 'En prueba, Q va al TI del siguiente FF. Así se cargan y leen estados internos en serie.', 229)
rule(392)

heading(12, 'RS maestro/esclavo', 413)
text(MARGIN, 432, 'En cada latch, R·E y S·E van a las NOR cruzadas del 10.', 10.8)
rs_master_slave()
table(340, 449, [50, 34, 34, 34, 70], [['RS en ↓C', '00', '01', '10', '11'], ['Q⁺', 'Q', '1', '0', 'prohibido']])
text(340, 497, 'Con C=1, el maestro recibe R y S.', 10.5)
text(340, 511, 'Al caer C, el esclavo recibe M y M′.', 10.5)
text(MARGIN, 533, 'Con RS=11, el maestro queda en M=M′=0. Al caer C, sus dos NOR se liberan juntas.', 11)
text(MARGIN, 547, 'La carrera se resuelve según los retardos. En GHDL se obtuvo Q=0 o Q=1 al invertirlos.', 11)
rule(557)

heading(13, 'JK maestro/esclavo', 577)
heading(14, 'JK por flanco ascendente', 577, 307)
text(MARGIN, 598, 'Reutilizá el circuito del 12 y cambiá las entradas.')
eq(MARGIN, 614, 'S = J·Q′     R = K·Q')
paragraph(MARGIN, 631, 'Q y Q′ salen del esclavo. Con JK=11 se activa una sola rama y Q conmuta una vez en ↓C.', 251, 10.9)
two_products(306, 612, [('J', 'Q′'), ('K′', 'Q')], 'D', q_complement=True)
eq(307, 658, 'D = J·Q′ + K′·Q', 10.4)
text(413, 658, 'Q y Q′ vuelven a las AND.', 10.2)
table(MARGIN, 667, [93, 108, 108, 108, 112],
      [['JK', '00', '01', '10', '11'], ['Q⁺', 'Q (guarda)', '0 (borra)', '1 (fija)', 'Q′ (invierte)']])
text(MARGIN, 712, 'Q inicial = 0. Se aplica el mismo J y K a ambos circuitos.', 10.7)
keys = ['C', 'J', 'K', 'Q13', 'Q14']
chart(MARGIN, 730, ['C', 'J', 'K', 'Q13 ↓', 'Q14 ↑'], [waves[key] for key in keys], falls=True)
text(MARGIN, 797, 'GHDL confirma que Q13 cambia en la bajada y Q14 en la subida.', 10.8)
footer(1)


# Page 2
header('15–18', 'Flip-flop T y registros')
heading(15, 'T con y sin habilitación', 99)
text(MARGIN, 119, 'Sin habilitación, U=T. Con habilitación E, U=T·E. En ↑C, U=1 invierte Q y U=0 lo guarda.')
label(MARGIN, 138, 'Con un FF D', color=TEAL)
label(307, 138, 'Con un FF JK', color=TEAL)
label(34, 159, 'U', color=INK)
wire((45, 156), (79, 156))
box(79, 152, 41, 21, 'XOR')
arrow((120, 162), (158, 162))
box(158, 150, 55, 24, 'FF D ↑C')
arrow((213, 162), (256, 162))
dot(225, 162)
label(260, 165, 'Q', color=INK)
wire((225, 162), (225, 184), (63, 184), (63, 168), (79, 168))
eq(34, 199, 'D = Q XOR U')
label(307, 165, 'U', color=INK)
wire((321, 162), (372, 162))
for y in (156, 168):
    arrow((372, 162), (372, y), (406, y))
dot(372, 162)
box(406, 150, 76, 24)
text(451, 165, 'FF JK ↑C', 9.5, 'Bold', align='center')
label(413, 159, 'J')
label(413, 171, 'K')
arrow((482, 162), (529, 162))
label(534, 165, 'Q', color=INK)
eq(307, 199, 'J = K = U')
keys = ['C', 'T', 'E', 'sin E', 'con E']
chart(MARGIN, 218, ['C', 'T', 'E', 'Q sin E', 'Q con E'], [waves[key] for key in keys])
text(MARGIN, 294, 'Ambas Q parten de 0. En la segunda subida, T=1 y E=0. Q sin E baja a 0 y Q con E queda en 1.', 11)
rule(305)

heading(16, 'Registro paralelo de 4 bits con reset', 326)
text(MARGIN, 345, 'Cada FF recibe un bit Aᵢ por una AND con RST′. Los cuatro comparten el reloj.')
for i in range(4):
    x, bit = 68+74*i, 3-i
    label(x+22, 362, f'A{bit}', 'center', INK)
    wire((x+22, 365), (x+22, 378))
    box(x, 378, 44, 16, 'AND', 8.9)
    arrow((x+22, 394), (x+22, 401))
    box(x, 401, 44, 18, 'FF D', 8.9)
    arrow((x+22, 419), (x+22, 427))
    label(x+22, 437, f'Q{bit}', 'center', INK)
    wire((x+33, 372), (x+33, 378), color=TEAL)
    wire((x-7, 409), (x, 409), color=TEAL)
    wire((x, 406), (x+4, 409), (x, 412), color=TEAL)
    label(x-9, 412, 'C', 'right', TEAL)
wire((57, 372), (323, 372), color=TEAL)
for i in range(4):
    x = 68+74*i+33
    wire((x-11, 369), (x-11, 375), color=WHITE, width=3.8)
    wire((x-11, 369), (x-11, 375))
    if i != 3:
        dot(x, 372, TEAL)
label(33, 375, 'RST′', color=TEAL)
label(379, 369, 'Ejemplo', color=TEAL)
paragraph(379, 386, 'Con A=1010 y RST=0, se carga 1010 en ↑C. Con RST=1, la siguiente ↑C deja 0000.', 182)
text(379, 431, 'Reset síncrono.', 10.1, color=MUTED)
rule(444)

heading(17, 'Registro de desplazamiento de 4 bits', 465)
text(MARGIN, 483, 'En cada ↑C, SI entra en Q0 y cada bit anterior pasa a la etapa siguiente. SO sale de Q3.')
label(33, 516, 'SI', color=INK)
for i in range(4):
    x = 62+i*119
    arrow((48 if i == 0 else x-24, 513), (x, 513))
    box(x, 503, 32, 20, 'AND', 8.5)
    label(x+16, 541, 'RST′', 'center', TEAL)
    arrow((x+16, 532), (x+16, 523), color=TEAL)
    arrow((x+32, 513), (x+48, 513))
    box(x+48, 501, 47, 24, f'D{i} ↑C', 9)
    label(x+107, 507, f'Q{i}', 'center')
arrow((514, 513), (551, 513))
label(554, 516, 'SO', color=INK)
keys = ['C', 'SI', 'Q0', 'Q1', 'Q2', 'Q3']
chart(MARGIN, 557, keys, [waves[key] for key in keys], pitch=13, words=['0001', '0010', '0101', '1011', '0110'])
text(MARGIN, 655, 'Estado inicial 0000. RST=1 borra los cuatro bits en la próxima subida, como en el 16.', 10.9)
rule(663)

heading(18, 'Desplazamiento con carga paralela', 684)
text(MARGIN, 702, 'Repetir por bit. Aᵢ es el dato paralelo. Conectar U0 a SI y Uᵢ a Q(i−1) para i>0.')
label(MARGIN, 720, 'Carga síncrona', color=TEAL)
label(307, 720, 'Carga asíncrona', color=TEAL)
for y, name in ((733, 'Uᵢ'), (744, 'Aᵢ')):
    label(33, y+3, name, color=INK)
    arrow((49, y), (67, y))
box(67, 727, 55, 23)
label(72, 736, '0')
label(72, 747, '1')
text(101, 742, 'MUX', 9.5, 'Bold', align='center')
arrow((122, 739), (152, 739))
box(152, 729, 38, 20, 'AND')
arrow((190, 739), (211, 739))
box(211, 727, 52, 24, 'D ↑C')
arrow((263, 739), (282, 739))
label(285, 742, 'Qᵢ', color=INK)
for x, yy, value in ((94, 750, 'LOAD'), (171, 749, 'RST′')):
    arrow((x, 761), (x, yy), color=TEAL)
    label(x, 773, value, 'center', TEAL)
text(33, 788, 'En ↑C, LOAD=1 carga Aᵢ y LOAD=0 desplaza Uᵢ.', 10.3)

label(307, 742, 'Uᵢ', color=INK)
arrow((323, 739), (359, 739))
box(359, 727, 138, 31)
text(428, 742, 'FF D ↑C del punto 10', 10.1, 'Bold', align='center')
label(378, 755, 'Pᵢ', 'center', TEAL)
label(467, 755, 'RSTᵢ', 'center', TEAL)
for x in (378, 467):
    arrow((x, 764), (x, 758), color=TEAL)
arrow((497, 739), (533, 739))
label(538, 742, 'Qᵢ', color=INK)
eq(307, 773, 'Pᵢ = LOAD·Aᵢ·RST′', 9.5)
eq(430, 773, 'RSTᵢ = RST + LOAD·Aᵢ′', 9.5)
text(307, 788, 'LOAD=1 carga sin flanco. RST=1 tiene prioridad.', 10.3)
text(MARGIN, 802, 'Con C=0, RST=0, LOAD=1 y A=1010, la carga asíncrona da 1010. La síncrona carga en ↑C.', 10.4)
footer(2)
pdf.save()
