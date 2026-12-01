from argparse import ArgumentParser
from importlib import import_module

from logisim_core import Project


parser = ArgumentParser()
parser.add_argument('blocks', nargs='*', default=['ttl','mux','adder'])
parser.add_argument('--output', default='output/logisim/Decodificadores-y-MUX-11-a-18.circ')
args = parser.parse_args()
p = Project('12 MUX 4 a 1' if 'mux' in args.blocks else '11 Decodificador 5 a 32')
for block in args.blocks:
    import_module(f'logisim_{block}').build(p)
p.write(args.output, 'tmp/logisim_vectors')
