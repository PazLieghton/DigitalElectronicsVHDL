from math import atan2, cos, sin
from pathlib import Path

from reportlab.lib.colors import HexColor
from reportlab.lib.pagesizes import A4
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.pdfgen import canvas


W, H = A4
ROOT = Path('output/pdf')
PDF = ROOT / '02-decodificadores-y-mux-explicado.pdf'
c = canvas.Canvas(str(PDF), pagesize=A4)
c.setTitle('Decodificadores y multiplexores · Ejercicios 1–18')
for name, file in [('Regular', 'calibri'), ('Bold', 'calibrib'), ('Mono', 'consola')]:
    pdfmetrics.registerFont(TTFont(name, f'C:/Windows/Fonts/{file}.ttf'))

INK = '#172d3c'
MUTED = '#48606d'
TEAL = '#08685d'
LIGHT = '#c3d5d3'
TINT = '#edf6f3'
L, R = 32, 307
END = W-32
COL = 256


def text(x, y, value, size=11, font='Regular', color=INK, align='left'):
    width = pdfmetrics.stringWidth(value, font, size)
    left = x-{'left': 0, 'center': width/2, 'right': width}[align]
    assert left >= 24 and left+width <= W-23 and 25 <= y <= H-16, (x, y, value)
    c.setFont(font, size)
    c.setFillColor(HexColor(color))
    {'left': c.drawString, 'center': c.drawCentredString, 'right': c.drawRightString}[align](x, H-y, value)
    return width


def para(x, y, value, width=COL, size=10.8, pitch=13):
    lines, line = [], ''
    for word in value.split():
        candidate = f'{line} {word}'.strip()
        if line and pdfmetrics.stringWidth(candidate, 'Regular', size) > width:
            lines.append(line)
            line = word
        else:
            line = candidate
    for i, line in enumerate([*lines, line]):
        text(x, y+i*pitch, line, size)
    return y+len(lines)*pitch


def eq(x, y, value, size=10.6):
    return text(x, y, value, size, 'Mono')


def lab(x, y, value, align='left', color=MUTED, size=9.4):
    text(x, y, value, size, 'Bold', color, align)


def line(*points, color=INK, width=.85, dash=None):
    c.setStrokeColor(HexColor(color))
    c.setLineWidth(width)
    c.setDash(dash or [])
    path = c.beginPath()
    path.moveTo(points[0][0], H-points[0][1])
    for x, y in points[1:]:
        path.lineTo(x, H-y)
    c.drawPath(path)
    c.setDash([])


def arrow(*points, color=INK):
    line(*points, color=color)
    (a, b), (x, y) = points[-2:]
    theta = atan2(y-b, x-a)
    path = c.beginPath()
    path.moveTo(x, H-y)
    for offset in (-.54, .54):
        path.lineTo(x-3.35*cos(theta+offset), H-y+3.35*sin(theta+offset))
    path.close()
    c.setFillColor(HexColor(color))
    c.drawPath(path, stroke=0, fill=1)


def dot(x, y):
    c.setFillColor(HexColor(INK))
    c.circle(x, H-y, 1.5, fill=1, stroke=0)


def box(x, y, w, h, value='', size=10):
    c.setStrokeColor(HexColor(INK))
    c.setFillColor(HexColor(TINT))
    c.setLineWidth(.85)
    c.roundRect(x, H-y-h, w, h, 2.2, stroke=1, fill=1)
    if value:
        text(x+w/2, y+h/2+size*.33, value, size, 'Bold', align='center')


def rule(y, x=L, end=END):
    line((x, y), (end, y), color=LIGHT, width=.6)


def head(number, title, y, x=L, indent=22):
    text(x, y, f'{number:02d}' if isinstance(number, int) else number, 11, 'Bold', TEAL)
    text(x+indent, y, title, 15.4, 'Bold')


def masthead(title, numbers):
    text(L, 48, title, 30, 'Bold')
    lab(END, 43, f'EJERCICIOS {numbers}', 'right', TEAL)
    text(L, 66, '′ = NOT   ·   + = OR   ·   AB = A AND B   ·   XOR = OR exclusiva   ·   Mayor peso a la izquierda.', 10.5, color=MUTED)
    line((L, 77), (END, 77), color=TEAL, width=1.1)


def footer(page):
    rule(812)
    text(L, 825, 'Electrónica Digital I', 9, color=MUTED)
    lab(END, 825, f'{page} / 2', 'right')
    c.showPage()


def table(x, y, widths, rows, pitch=15, size=10.4):
    c.setFillColor(HexColor(TINT))
    c.rect(x, H-y-pitch, sum(widths), pitch, stroke=0, fill=1)
    for i, row in enumerate(rows):
        assert len(widths) == len(row)
        pos = x
        for width, value in zip(widths, row):
            font = 'Bold' if i == 0 else 'Regular'
            assert pdfmetrics.stringWidth(value, font, size) < width-4, value
            text(pos+width/2, y+pitch*.72+i*pitch, value, size, font, align='center')
            pos += width
    rule(y+len(rows)*pitch, x, x+sum(widths))


def source(x, y, part, slug=None):
    url = 'https://www.ti.com/lit/ds/symlink/' + (slug or f'sn{part.lower()}') + '.pdf'
    width = text(x, y, part, 9.2, 'Bold', TEAL)
    c.linkURL(url, (x, H-y-3, x+width, H-y+9))


def segment_display(x, y):
    # Physical positions of a common-cathode seven-segment digit.
    for dy, name in ((0, 'a'), (23, 'g'), (46, 'd')):
        line((x+4, y+dy), (x+24, y+dy), color=TEAL, width=2.8)
        lab(x+14, y+dy+(-5 if name=='a' else 13), name, 'center')
    for dx, dy, name in ((0, 0, 'f'), (28, 0, 'b'), (0, 23, 'e'), (28, 23, 'c')):
        line((x+dx, y+dy+4), (x+dx, y+dy+19), color=TEAL, width=2.8)
        lab(x+dx+(-6 if dx == 0 else 6), y+dy+15, name, 'right' if dx == 0 else 'left')


# First page · converters and decoders.
masthead('Decodificadores', '1–10')
head(1, 'BCD 8421 a exceso 3', 103)
text(L, 122, 'ABCD pesa 8, 4, 2, 1. Sumá 0011 al BCD.')
eq(L, 144, 'W = A+B(C+D)')
eq(160, 144, 'X = B XOR (C+D)')
eq(L, 160, 'Y = (C XOR D)′')
eq(160, 160, 'Z = D′')
text(L, 178, 'Ejemplo   0101 (5) → 1000 (8).', 10.7)
rule(190, L, L+COL)

head(2, 'BCD a 7 segmentos', 210)
text(L, 229, 'Cátodo común a GND. Un 1 enciende.', 10.8)
for i, expr in enumerate([
    'a = A+C+B′D′+BD', 'b = B′+C′D′+CD', 'c = B+C′+D',
    'd = A+B′D′+B′C+CD′+BC′D', 'e = B′D′+CD′',
    'f = A+BC′+BD′+C′D′', 'g = A+B′C+BC′+CD′',
]):
    eq(L, 249+i*13, expr, 10.4)
segment_display(224, 253)
text(L, 347, 'Llevá cada salida al segmento por una resistencia.', 10.6)
text(L, 362, 'Para el 2 se encienden a, b, d, e y g.', 10.6)
rule(375, L, L+COL)

head(3, 'Binario de 4 bits a Gray', 395)
eq(L, 415, 'G3 = B3')
eq(160, 415, 'G2 = B3 XOR B2')
eq(L, 431, 'G1 = B2 XOR B1')
eq(160, 431, 'G0 = B1 XOR B0')
text(L, 451, 'Ejemplo   0111 → 0100. Copiá B3 y usá tres XOR.', 10.5)

head(4, 'Decodificador 2 → 4', 103, R)
text(R, 122, 'Una AND por cada combinación de AB.')
table(R, 131, [54, 50, 50, 50, 52], [
    ['AB', '00', '01', '10', '11'],
    ['AND', 'A′B′', 'A′B', 'AB′', 'AB'],
    ['Y3…Y0', '0001', '0010', '0100', '1000'],
])
para(R, 194, 'Con enable, agregá E a cada AND. E=1 conserva la tabla y E=0 da 0000.', size=10.8)
text(R, 225, 'Ejemplo verificado   AB=10, E=1 → 0100.', 10.5)
rule(238, R)

head(5, 'Decodificador 3 → 8', 258, R)
text(R, 277, 'Tres NOT y ocho AND de tres entradas.', 10.8)
for i, (low, high) in enumerate(zip(('A′B′C′', 'A′B′C', 'A′BC′', 'A′BC'), ('AB′C′', 'AB′C', 'ABC′', 'ABC'))):
    eq(R, 296+i*12, f'Y{i}={low}')
    eq(R+126, 296+i*12, f'Y{i+4}={high}')
rule(343, R)

head(6, '3 → 8 con dos bloques 2 → 4', 363, R)
text(R, 382, 'A elige el bloque. BC elige la salida dentro de él.', 10.6)
lab(R, 419, 'B, C', color=INK)
line((R+25, 416), (R+44, 416))
for y, enable, outputs in ((402, 'E=A′', 'Y0…Y3'), (430, 'E=A', 'Y4…Y7')):
    arrow((R+44, 416), (R+44, y), (R+69, y))
    box(R+69, y-10, 100, 20, f'2 → 4   {enable}')
    arrow((R+169, y), (R+192, y))
    lab(R+197, y+3, outputs, color=INK)
dot(R+44, 416)
text(R, 453, 'A=1 y BC=01 activan Y5.', 10.7)
rule(465)

head(7, 'Función con decodificador', 486)
text(L, 506, 'Conectá ABCD al 4 → 16. Usá una OR.', 10.7)
eq(L, 524, 'F = Y1+Y3+Y5+Y7+Y9+Y11+Y13+Y15', 10.1)
text(L, 543, 'Todos los índices son impares, por eso F=D.', 10.6)

head(8, 'Sumador con decodificador', 486, R)
text(R, 506, 'Conectá A, B, Cin al 3 → 8. Usá dos OR.', 10.7)
eq(R, 524, 'S = Y1+Y2+Y4+Y7')
eq(R, 541, 'Cout = Y3+Y5+Y6+Y7')
text(L, 561, 'En 7 y 8, si la salida elegida del decodificador vale 0, conectá esas mismas líneas a una NAND.', 10.7)
rule(571)

head(9, '74HC138 y 74HC139', 592)
table(L, 602, [99, 106, 206, 120], [
    ['Integrado', 'Bloques', 'Habilitación (sufijo n = activo en 0)', 'Entradas de dirección'],
    ['74HC138', '1 de 3 → 8', 'G1=1, G2A_n=0, G2B_n=0', 'C, B, A'],
    ['74HC139', '2 de 2 → 4', 'G_n=0 en cada bloque', 'A1, A0 (B, A)'],
], pitch=14.5, size=10.1)
text(L, 662, 'Alimentación HC de 2 a 6 V. La salida elegida vale 0. Inhabilitado, todas valen 1.', 10.7)
text(L, 676, 'Hojas de Texas Instruments', 9.3, color=MUTED)
source(149, 676, '74HC138')
source(196, 676, '74HC139')
rule(686)

head(10, 'Decodificador 4 → 16 con salidas activas en 0', 707)
text(L, 726, 'Selección S3S2S1S0. En=0 habilita. Con En=1, todas las salidas quedan en 1.', 10.8)
lab(L, 744, 'a) Con compuertas 74HCxx', color=TEAL)
lab(R, 744, 'b) Con dos 74HC138', color=TEAL)
text(L, 759, '74HC04 invierte En y los cuatro bits.', 10.5)
para(L, 773, '74HC08 da P0…P3 con S3S2 y Q0…Q3 con S1S0. Son los cuatro productos del punto 4.', size=10.5, pitch=12)
eq(L, 801, '74HC10   Y(4p+q)=NAND(En′, Pp, Qq)', 9.3)
text(R, 759, 'En ambos, CBA=S2S1S0 y G2A_n=En.', 10.5)
table(R, 767, [104, 70, 82], [['Salidas', 'G1', 'G2B_n'], ['Y0…Y7', '1', 'S3'], ['Y8…Y15', 'S3', '0']], pitch=13, size=10)
footer(1)


# Second page · cascades, data selection and ALU.
masthead('Multiplexores y ALU', '11–18')
head(11, 'Decodificador 5 → 32 con 74HC139 y 74HC138', 103)
text(L, 122, 'Los dos bits altos eligen qué 138 se habilita. Los tres bajos eligen una de sus ocho salidas.')
box(99, 136, 124, 82)
text(163, 158, '½ 74HC139', 12.3, 'Bold', align='center')
for y, net, pin in ((160, 'S4', 'A1'), (180, 'S3', 'A0'), (199, 'En', 'G_n')):
    lab(53, y+3, net, 'right', INK)
    arrow((59, y), (99, y))
    lab(107, y+3 if y != 160 else y+11, pin)
for k in range(4):
    y = 142+22*k
    lab(233, y-3, f'Y{k}', color=TEAL)
    arrow((223, y), (326, y), color=TEAL)
    box(326, y-8, 120, 16)
    lab(331, y+3, 'G2A_n', color=TEAL, size=8.2)
    text(403, y+3, '74HC138', 10.2, 'Bold', align='center')
    arrow((446, y), (482, y))
    lab(487, y+3, f'Y{8*k}…Y{8*k+7}', color=INK)
text(L, 233, 'En=0 habilita al 139. En cada 138, CBA=S2S1S0, G1=1 y G2B_n=0.', 10.8)
text(L, 249, 'Ejemplo   S4S3=10 y S2S1S0=011 → Y19=0. Con En=1, todas las salidas valen 1.', 10.7)
rule(262)

head(12, 'MUX 4 → 1 con AND, OR y NOT', 283)
text(L, 302, 'S1S0 elige I0, I1, I2 o I3. Solo la AND correspondiente deja pasar su dato.', 10.9)
terms = ['I0, S1′, S0′', 'I1, S1′, S0', 'I2, S1, S0′', 'I3, S1, S0']
for i, value in enumerate(terms):
    y = 321+22*i
    lab(L, y+3, value, color=INK)
    arrow((94, y), (113, y))
    box(113, y-8, 44, 16, 'AND', 9.1)
    elbow = (191, 170, 170, 191)[i]
    # Give the OR four distinct input pins. Route upper and lower rows in order.
    pin = 344+i*7
    line((157, y), (elbow, y), (elbow, pin), (206, pin))
box(206, 336, 45, 37, 'OR')
arrow((251, 354), (274, 354))
lab(278, 357, 'Y', color=INK)
for xx, val in ((L, 'S1'), (151, 'S0')):
    lab(xx, 409, val, color=INK)
    arrow((xx+13, 406), (xx+25, 406))
    box(xx+25, 399, 30, 14, 'NOT', 8.4)
    arrow((xx+55, 406), (xx+70, 406))
    lab(xx+74, 409, val+'′', color=INK)

lab(R, 321, 'Cronograma · I0=0, I1=1, I2=1, I3=0', color=TEAL)
x0, tick = 350, 51
for i, picked in enumerate((0, 1, 3, 2)):
    lab(x0+tick*(i+.5), 343, f'I{picked}', 'center')
    line((x0+tick*i, 348), (x0+tick*i, 403), color=LIGHT, width=.55, dash=[1, 2])
line((x0+4*tick, 348), (x0+4*tick, 403), color=LIGHT, width=.55, dash=[1, 2])
for i, (name, data) in enumerate([('S1', (0, 0, 1, 1)), ('S0', (0, 1, 1, 0)), ('Y', (0, 1, 0, 1))]):
    y = 362+i*18
    lab(338, y, name, 'right', INK)
    pts = [(x0, y-data[0]*7)]
    for j, level in enumerate(data):
        pts.extend([(x0+tick*j, y-level*7), (x0+tick*(j+1), y-level*7)])
    line(*pts, color=TEAL, width=1.15)
rule(422)

head(13, 'MUX 8 → 1', 443)
text(L, 462, 'Los dos MUX 4 → 1 usan S1 y S0 en común.', 10.6)
for y, data, select in ((482, 'I0…I3', '0'), (511, 'I4…I7', '1')):
    lab(L, y+3, data, color=INK)
    arrow((L+38, y), (93, y))
    box(93, y-10, 79, 20, 'MUX 4 → 1')
    pin = 491 if select == '0' else 502
    arrow((172, y), (185, y), (185, pin), (204, pin))
box(204, 479, 64, 35)
lab(209, 494, '0')
lab(209, 505, '1')
text(241, 500, '2 → 1', 10, 'Bold', align='center')
arrow((268, 497), (280, 497))
lab(284, 501, 'Y', color=INK)
arrow((238, 530), (238, 514), color=TEAL)
lab(238, 541, 'S2', 'center', TEAL)
text(L, 558, 'S2=0 elige I0…I3. S2=1 elige I4…I7.', 10.5)

head(14, 'Integrados multiplexores', 443, R)
table(R, 454, [62, 58, 66, 70], [
    ['CI', 'MUX', 'G_n', 'Al inhabilitar'],
    ['74HC151', '1 × 8→1', '1 común', 'Y=0, W=1'],
    ['74HC153', '2 × 4→1', '1 por MUX', 'Y=0'],
    ['74LS157', '4 × 2→1', '1 común', 'Y=0'],
], pitch=14.2, size=9.5)
text(R, 524, 'G_n=0 habilita. Selectores comunes en 153 y 157.', 10.2)
text(R, 537, '151 da Y directa y W invertida. 157 elige A (0) o B (1).', 10)
text(R, 552, 'Hojas TI', 9.2, color=MUTED)
source(R+37, 552, '74HC151')
source(R+87, 552, '74HC153')
source(R+137, 552, '74LS157')
rule(567)

head('15–16', 'Funciones por MUX', 588, indent=47)
text(L, 606, 'Fijá los selectores y leé F con el bit libre en 0 y en 1. El par 00 → 0, 01 → bit, 10 → bit′, 11 → 1.', 10.6)
table(L, 615, [42, 113, 47, 47, 47, 47, 47, 47, 47, 47], [
    ['Punto', 'MUX y selectores', 'I0', 'I1', 'I2', 'I3', 'I4', 'I5', 'I6', 'I7'],
    ['15', '4 → 1 · AB', 'C', 'C', '0', '1', '—', '—', '—', '—'],
    ['16', '8 → 1 · ABC', '0', '0', '1', '1', '0', 'D′', '0', 'D′'],
], pitch=14.3, size=10.4)
text(L, 673, 'Ejemplo del 16   ABC=101 → F(1010)=1 y F(1011)=0, así que I5=D′.', 10.6)
rule(681)

head(17, 'Sumador con MUX 4 → 1', 703)
para(L, 721, 'Usá los dos MUX de un 74HC153. AB son los selectores comunes y ambos G_n van a 0.', size=10.5, pitch=12)
table(L, 739, [62, 48, 48, 48, 50], [
    ['AB', '00', '01', '10', '11'],
    ['Datos de S', 'Cin', 'Cin′', 'Cin′', 'Cin'],
    ['Datos de Cout', '0', 'Cin', 'Cin', '1'],
], pitch=13.5, size=9.8)
text(L, 793, 'Con un MUX simple para S, Cout=AB+(A+B)·Cin.', 10.2)
text(L, 806, 'GHDL verifica los 8 casos. Ej. 110 → S=0, Cout=1.', 10.1)

head(18, 'ALU de 1 bit', 703, R)
text(R, 721, 'S1S0 entra al 2 → 4 y activa un único E.', 10.5)
table(R, 729, [48, 52, 52, 52, 52], [
    ['S1S0', '00', '01', '10', '11'],
    ['E activo', 'E0', 'E1', 'E2', 'E3'],
    ['Dato', 'AB', 'A+B', 'A′', 'S'],
], pitch=12.5, size=10)
eq(R, 780, 'Y = E0·AB + E1·(A+B) + E2·A′ + E3·S', 9.9)
eq(R, 793, 'Cout = E3·C', 9.9)
text(R, 806, 'S y C son suma y acarreo del sumador del 17.', 10.1)
footer(2)
c.save()
