from pathlib import Path
from re import sub
from xml.etree.ElementTree import Element, SubElement, ElementTree, indent


def loc(point):
    return f'({point[0]},{point[1]})'


def circuit_name(name):
    return 'E' + sub(r'[^a-zA-Z0-9]+', '_', name).strip('_')


def attrs(parent, values):
    for key, value in values.items():
        if isinstance(value, bool):
            value = str(value).lower()
        SubElement(parent, 'a', {'name': key.replace('_', '-'), 'val': str(value)})


class Circuit:
    def __init__(self, parent, name):
        self.name = circuit_name(name)
        self.elem = Element('circuit', {'name': self.name})
        parent.append(self.elem)
        attrs(self.elem, {'circuit': self.name, 'appearance': 'logisim_evolution'})
        self.vectors = None

    def comp(self, lib, name, at, **parameters):
        spec = {'name': circuit_name(name) if lib is None else name, 'loc': loc(at)}
        if lib is not None:
            spec['lib'] = str(lib)
        node = SubElement(self.elem, 'comp', spec)
        attrs(node, parameters)
        return node

    def wire(self, *points):
        for a, b in zip(points, points[1:]):
            if a == b:
                continue
            if a[0] != b[0] and a[1] != b[1]:
                raise ValueError(f'{self.name}: diagonal {a} → {b}')
            SubElement(self.elem, 'wire', {'from': loc(a), 'to': loc(b)})

    def pin(self, label, at, output=False, width=1, **settings):
        properties = {'facing': 'west' if output else 'east', 'width': width, 'output': output,
                      'label': label, 'tristate': False}
        properties.update(settings)
        return self.comp(0, 'Pin', at, **properties)

    def source(self, label, start, *path, width=1, **settings):
        self.pin(label, start, width=width, **settings)
        self.wire(start, *path)

    def tap(self, label, start, *path, width=1, facing='east'):
        self.comp(0, 'Tunnel', start, label=label, width=width, facing=facing)
        self.wire(start, *path)

    def const(self, value, at, width=1, facing='east'):
        return self.comp(0, 'Constant', at, value=hex(value), width=width, facing=facing)

    def text(self, value, at, size=14):
        return self.comp(7, 'Text', at, text=value, font=f'SansSerif plain {size}', halign='center', valign='center')

    def header(self, title, subtitle, center=390):
        self.text(title, (center, 60), 24)
        self.text(subtitle, (center, 90), 14)

    def appearance(self, inputs, outputs):
        ports = [(pin, point, False) for pin, point in inputs] + [(pin, point, True) for pin, point in outputs]
        x0 = min(x for _, (x, _), _ in ports)
        x1 = max(x for _, (x, _), _ in ports)
        y0 = min(y for _, (_, y), _ in ports)-15
        y1 = max(y for _, (_, y), _ in ports)+15
        for a in self.elem.findall('a'):
            if a.get('name') == 'appearance':
                a.set('val', 'custom')
        diagram = Element('appear')
        self.elem.insert(0, diagram)
        SubElement(diagram,'rect', {'x':str(100+x0), 'y':str(100+y0), 'width':str(x1-x0),
                                   'height':str(y1-y0), 'fill':'#f1f7f5','stroke':'#28444a','stroke-width':'2'})
        SubElement(diagram,'text', {'x':str(100+(x0+x1)//2),'y':str(104+(y0+y1)//2),
                                   'text-anchor':'middle','font-family':'SansSerif','font-size':'12'}).text='Sumador'
        for pin, (x, y), out in ports:
            SubElement(diagram, 'circ-port', {'pin':f'{pin[0]},{pin[1]}','x':str(100+x-4),
                                             'y':str(100+y-4),'width':'8','height':'8',
                                             'dir':'out' if out else 'in'})
        SubElement(diagram,'circ-anchor',{'facing':'east','x':'97','y':'97','width':'6','height':'6'})

    def vector(self, header, rows):
        if not isinstance(header, str):
            header = ' '.join(header)
        self.vectors = header+'\n'+''.join((r if isinstance(r, str) else ' '.join(map(str, r)))+'\n' for r in rows)


class Project:
    def __init__(self, main):
        self.elem = Element('project', source='4.1.0', version='1.0')
        for k, library in enumerate(['Wiring','Gates','Plexers','Arithmetic','Memory','I/O','TTL','Base']):
            SubElement(self.elem, 'lib', {'desc':'#'+library,'name':str(k)})
        SubElement(self.elem,'main',name=circuit_name(main))
        options = SubElement(self.elem,'options')
        attrs(options, {'simlimit':10000,'simrand':0})
        toolbar = SubElement(self.elem,'toolbar')
        SubElement(toolbar,'tool',lib='7',name='Poke Tool')
        SubElement(toolbar,'tool',lib='7',name='Edit Tool')
        SubElement(toolbar,'tool',lib='0',name='Pin')
        self.circuits = []

    def circuit(self,name):
        result = Circuit(self.elem,name)
        self.circuits.append(result)
        return result

    def write(self,path,vectors):
        path, vectors = Path(path), Path(vectors)
        path.parent.mkdir(parents=True, exist_ok=True)
        vectors.mkdir(parents=True, exist_ok=True)
        for c in sorted(self.circuits,key=lambda circuit: circuit.name):
            self.elem.remove(c.elem)
            self.elem.append(c.elem)
            if c.vectors is not None:
                (vectors/(c.name+'.txt')).write_text(c.vectors,encoding='utf-8')
        indent(self.elem)
        ElementTree(self.elem).write(path,encoding='utf-8',xml_declaration=True)
