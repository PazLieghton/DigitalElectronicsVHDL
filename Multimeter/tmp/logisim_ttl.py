from itertools import product


def port(origin, number, height=60):
    x, y = origin
    if number < 8:
        return x + 20*number - 10, y + height - 30
    return x + 330 - 20*number, y - 30


def terminal(origin, number, distance=40, height=60):
    x, y = port(origin, number, height)
    return (x, y + (distance if number < 8 else -distance))


def ttl_pin(c, origin, number, label, output=False, distance=40, height=60):
    a = port(origin, number, height)
    b = terminal(origin, number, distance, height)
    facing = 'south' if number > 8 else 'north'
    c.pin(label, b, output=output, facing=facing, labelloc='north' if number > 8 else 'south',
          labelfont='SansSerif plain 11')
    c.wire(a, b)


def ttl_tunnel(c, origin, number, label, distance=20):
    a = port(origin, number)
    # Keep all electrical points on the simulator's ten-pixel grid.
    b = terminal(origin, number, distance)
    c.tap(label, b, a, facing='south' if number > 8 else 'north')


def ttl_const(c, origin, number, value):
    a = port(origin, number)
    b = terminal(origin, number, 20)
    c.const(value, b, facing='south' if number > 8 else 'north')
    c.wire(a, b)


def decoder(p):
    c = p.circuit('11 Decodificador 5 a 32')
    c.header('11  Decodificador 5 a 32', 'S4 y S3 eligen el 74138. S2, S1 y S0 eligen una salida en ese integrado.', center=470)
    for idx, label in enumerate(['En','S4','S3','S2','S1','S0']):
        y = 150+40*idx
        c.source(label, (80,y),(120,y))
        c.tap(label,(120,y),facing='west')
    top = (190,330)
    c.comp(6,'74139',top)
    c.text('Selección de bloque', (270, 240), 14)
    for pin,label in [(1,'En'),(2,'S3'),(3,'S4'),(4,'g0'),(5,'g1'),(6,'g2'),(7,'g3')]:
        ttl_tunnel(c,top,pin,label,20 if pin%2 else 50)
    for pin,value in [(13,0),(14,0),(15,1)]:
        ttl_const(c,top,pin,value)
    for group, at in enumerate([(460,230),(690,230),(460,490),(690,490)]):
        x,y = at
        c.comp(6,'74138',at)
        for pin,label in [(1,'S0'),(2,'S1'),(3,'S2'),(4,f'g{group}')]:
            ttl_tunnel(c,at,pin,label,20 if pin%2 else 50)
        ttl_const(c,at,5,0)
        ttl_const(c,at,6,1)
        for bit, dip in enumerate((15,14,13,12,11,10,9,7)):
            ttl_pin(c,at,dip,f'Y{8*group+bit}',output=True,distance=30+20*(bit%2) if dip>8 else 60)
        c.text(f'Bloque {group}  ·  Y{group*8} a Y{group*8+7}', (x+80,y+139), 13)
    c.text('En = 0 habilita. La salida seleccionada vale 0.', (470,666), 15)
    c.text('Ejemplo  S4…S0 = 10011  →  Y19 = 0', (470,691), 14)
    c.vector(['En','S4','S3','S2','S1','S0']+[f'Y{k}' for k in range(32)],
        [(e,*[n>>b&1 for b in range(4,-1,-1)],*[int(e or k!=n) for k in range(32)])
         for e,n in product(range(2),range(32))])


def chip151(p):
    c = p.circuit('14a 74HC151')
    c.header('14a  74HC151', 'Modelo lógico 74151 · un MUX 8 a 1 con dos salidas complementarias.')
    at = (310,280)
    c.comp(6,'74151',at)
    for d,dip in enumerate((4,3,2,1,15,14,13,12)):
        ttl_pin(c,at,dip,f'D{d}',distance=50+20*(d%2))
    for dip,label in [(11,'S0'),(10,'S1'),(9,'S2'),(7,'En')]:
        ttl_pin(c,at,dip,label,distance=60 if dip in (11,9) else 40)
    ttl_pin(c,at,5,'Y',output=True)
    ttl_pin(c,at,6,'W',output=True,distance=60)
    c.text('En = 0 selecciona D0…D7. En = 1 fuerza Y = 0 y W = 1.', (390,425))
    rows = []
    for en,idx,pattern in product(range(2),range(8), (0,255,*[1<<i for i in range(8)])):
        vals = [(pattern>>i)&1 for i in range(8)]
        y = vals[idx] if not en else 0
        rows.append((en,idx>>2,idx>>1&1,idx&1,*vals,y,1-y))
    c.vector(['En','S2','S1','S0']+[f'D{i}' for i in range(8)]+['Y','W'], rows)


def chip153(p):
    c = p.circuit('14b 74HC153')
    c.header('14b  74HC153', 'Modelo lógico 74153 · dos MUX 4 a 1 con selectores comunes.')
    at = (310,280)
    c.comp(6,'74153',at)
    for block, group in enumerate(((6,5,4,3),(10,11,12,13)),start=1):
        for i,dip in enumerate(group):
            ttl_pin(c,at,dip,f'D{block}{i}',distance=40+20*(i%2),height=80)
    for dip,label in [(14,'S0'),(2,'S1'),(1,'En1'),(15,'En2')]:
        ttl_pin(c,at,dip,label,distance=40 if dip in (14,2) else 60,height=80)
    for dip,label in [(7,'Y1'),(9,'Y2')]:
        ttl_pin(c,at,dip,label,output=True,distance=40,height=80)
    c.text('Cada entrada En baja habilita su MUX. Con En alta, su salida vale 0.', (390,445))
    rows = []
    for en1,en2,idx,pattern in product(range(2),range(2),range(4),(0,255,*[1<<i for i in range(8)])):
        v = [pattern>>i&1 for i in range(8)]
        rows.append((en1,en2,idx>>1,idx&1,*v,(1-en1)&v[idx],(1-en2)&v[idx+4]))
    c.vector(['En1','En2','S1','S0']+[f'D{g}{i}' for g in (1,2) for i in range(4)]+['Y1','Y2'],rows)


def chip157(p):
    c = p.circuit('14c 74LS157')
    c.header('14c  74LS157', 'Modelo lógico 74157 · cuatro MUX 2 a 1 con selección y habilitación comunes.')
    at = (310,280)
    c.comp(6,'74157',at)
    for i,(a,b,y) in enumerate([(2,3,4),(5,6,7),(11,10,9),(14,13,12)],start=1):
        ttl_pin(c,at,a,f'A{i}')
        ttl_pin(c,at,b,f'B{i}',distance=60)
        ttl_pin(c,at,y,f'Y{i}',output=True)
    ttl_pin(c,at,1,'S')
    ttl_pin(c,at,15,'En',distance=60)
    c.text('Con En = 0, S = 0 elige las A y S = 1 elige las B.', (390,425))
    c.text('Con En = 1, todas las Y valen 0.', (390,450))
    rows=[]
    for en,sel,pattern in product(range(2),range(2),(0,255,*[1<<i for i in range(8)])):
        a = [pattern>>i&1 for i in range(0,8,2)]
        b = [pattern>>i&1 for i in range(1,8,2)]
        rows.append((en,sel,*a,*b,*([0]*4 if en else b if sel else a)))
    c.vector(['En','S']+[f'{p}{i}' for p in ('A','B','Y') for i in range(1,5)],rows)


def build(p):
    decoder(p)
    chip151(p)
    chip153(p)
    chip157(p)
