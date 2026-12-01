from pathlib import Path
from math import cos, sin, atan2
from reportlab.pdfgen import canvas
from reportlab.lib.pagesizes import A4, landscape
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.lib.colors import HexColor

PDF=Path("output/pdf/05-biestables-10-a-18.pdf")
W,H=landscape(A4)
for face,file in [('Reg','calibri.ttf'),('Bold','calibrib.ttf'),('Mono','consola.ttf')]:
    pdfmetrics.registerFont(TTFont(face,'C:/Windows/Fonts/'+file))
c=canvas.Canvas(str(PDF),pagesize=(W,H))
c.setTitle("Biestables · Ejercicios 10 a 18")
c.setAuthor("Electrónica digital")
ink='#182d3c'; muted='#455f6a'; accent='#116b64'; light='#c2d7d5'; tint='#edf5f3'; bg='#ffffff'
def txt(x,y,s,sz=10,face='Reg',color=ink,anchor='left'):
    c.setFillColor(HexColor(color)); c.setFont(face,sz)
    {'left':c.drawString,'mid':c.drawCentredString,'right':c.drawRightString}[anchor](x,H-y,s)
def line(x1,y1,x2,y2,color=ink,lw=.85,dash=None):
    c.setStrokeColor(HexColor(color)); c.setLineWidth(lw); c.setDash(dash or [])
    c.line(x1,H-y1,x2,H-y2);c.setDash([])
def path(*pts,color=ink,lw=.85):
    for (x,y),(a,b) in zip(pts,pts[1:]):line(x,y,a,b,color,lw)
def tip(x1,y1,x2,y2,color=ink):
    a=atan2(y2-y1,x2-x1)
    p=c.beginPath();p.moveTo(x2,H-y2)
    for d in (-.48,.48):
        p.lineTo(x2-3.3*cos(a+d),H-(y2-3.3*sin(a+d)))
    p.close();c.setFillColor(HexColor(color));c.drawPath(p,stroke=0,fill=1)
def arrow(*pts):
    path(*pts);tip(*pts[-2],*pts[-1])
def node(x,y):
    c.setFillColor(HexColor(ink));c.circle(x,H-y,1.4,stroke=0,fill=1)
def box(x,y,w,h,name,fill=tint,sz=9):
    c.setFillColor(HexColor(fill));c.setStrokeColor(HexColor(ink));c.setLineWidth(.8)
    c.roundRect(x,H-y-h,w,h,2.5,fill=1,stroke=1)
    txt(x+w/2,y+h/2+sz*.31,name,sz,'Bold',anchor='mid')
def sec(x,y,num,name):
    txt(x,y,str(num).zfill(2),10,'Bold',accent)
    txt(x+20,y,name,14.5,'Bold')
def note(x,y,s):txt(x,y,s,9.1,color=muted)
def mono(x,y,s,size=8.8):txt(x,y,s,size,'Mono')
def caption(x,y,s):txt(x,y,s,9.3,'Bold',accent)
def short_rule(x,y,w=248):line(x,y,x+w,y,light,.55)
def table(x,y,rows,widths):
    width=sum(widths)
    c.setFillColor(HexColor(tint));c.rect(x,H-y-13,width,13,stroke=0,fill=1)
    for i,row in enumerate(rows):
        off=0
        for cell,w in zip(row,widths):
            txt(x+off+w/2,y+9.3+i*13,cell,8.8,'Bold' if i==0 else 'Reg',anchor='mid')
            off+=w
    line(x,y+len(rows)*13,x+width,y+len(rows)*13,light,.6)

def wavedata(stim):
    clock=[]; series={k:[] for k in ('J','K','T','E','SI','Q13','Q14','Q','Q(E)','Q0','Q1','Q2','Q3')}
    q13=q14=qt=qe=reg=0
    for j,k,t,e,si in stim:
        for s in range(4):
            clk=int(s in (1,2))
            if s==1:
                q14=(j & (1-q14))|((1-k)&q14)
                qt^=t;qe^=(t&e);reg=((reg<<1)|si)&15
            if s==3:
                q13=(j & (1-q13))|((1-k)&q13)
            clock.append(clk)
            for key,val in dict(J=j,K=k,T=t,E=e,SI=si,Q13=q13,Q14=q14,Q=qt,**{'Q(E)':qe},**{'Q'+str(i):(reg>>i)&1 for i in range(4)}).items():
                series[key].append(val)
    return {'CLK':clock,**series}
stim=list(zip([1,0,0,1,1],[0,0,1,1,1],[1,1,0,1,1],[1,0,0,1,1],[1,0,1,1,0]))
waves=wavedata(stim)
assert [waves['Q13'][i] for i in range(3,20,4)]==[1,1,0,1,0]
assert [waves['Q14'][i] for i in range(1,20,4)]==[1,1,0,1,0]
assert [waves['Q(E)'][i] for i in range(1,20,4)]==[1,1,1,0,1]
assert [sum(waves['Q'+str(j)][i]<<j for j in range(4)) for i in range(1,20,4)]==[1,2,5,11,6]
def wave(x,y,rows,width=246,pitch=12):
    x0=x+30;dx=(width-31)/20
    for i in range(6):line(x0+i*4*dx,y-4,x0+i*4*dx,y+len(rows)*pitch-4,light,.45,[1,2])
    for l,(key,lab) in enumerate(rows):
        yy=y+l*pitch+5; a=waves[key]
        txt(x+25,yy-1,lab,8,'Mono',anchor='right')
        for i,v in enumerate(a):
            t=x0+i*dx; h=yy-6*v
            if i and a[i-1]!=v:line(t,yy-6*a[i-1],t,h,accent,1)
            line(t,h,t+dx,h,accent,1)

x1,x2,x3=22,303,578
txt(x1,34,"Biestables",28,'Bold')
txt(151,33,"Ejercicios 10–18",16,'Reg',muted)
txt(W-22,29,"Q+ = estado siguiente     ·     Q′ = complemento",10,'Reg',muted,'right')
line(22,47,W-22,47,accent,1.1)
line(289,61,289,552,light,.6);line(564,61,564,552,light,.6)

# 10. Same asynchronous controls on master and slave.
x=x1
sec(x,72,10,"D con preset y reset")
txt(x,88,"P y CLR son asíncronos y comunes a ambos latches.")
txt(x,106,"D",9,'Bold');arrow((x+9,103),(x+25,103))
box(x+25,93,80,20,"D · E=CLK′")
arrow((x+105,103),(x+143,103));txt(x+124,100,"M",8,anchor='mid')
box(x+143,93,80,20,"D · E=CLK")
arrow((x+223,103),(x+243,103));txt(x+246,106,"Q",9,'Bold')
caption(x,131,"Interior de cada latch · X = D o M")
# Two NOR gates with cross-coupled feedback. External AND/OR nets.
for y,inputs,force,name in [(151,"P′, E, X′","CLR","R"),(185,"CLR′, E, X","P","S")]:
    txt(x+45,y+3,inputs,8.7,'Reg',anchor='right')
    arrow((x+48,y),(x+60,y))
    box(x+60,y-7,29,14,"AND",sz=7.6)
    path((x+89,y),(x+99,y),(x+99,y-3),(x+110,y-3))
    txt(x+89,y+12,force,8,'Reg')
    path((x+103,y+9),(x+106,y+9),(x+106,y+3),(x+110,y+3))
    box(x+110,y-7,23,14,"OR",sz=7.6)
    txt(x+143,y-4,name,7.5,'Reg',anchor='mid')
    path((x+133,y),(x+161,y))
    box(x+161,y-7,36,14,"NOR",sz=7.6)
    path((x+197,y),(x+231,y));node(x+205,y)
    txt(x+235,y+3,"q" if name=="R" else "q′",9,'Bold')
path((x+205,151),(x+205,157),(x+151,176),(x+151,181),(x+161,181))
path((x+205,185),(x+205,179),(x+151,160),(x+151,155),(x+161,155))
txt(x,211,"P,CLR = 10 fija Q=1. 01 fija Q=0. 11 es prohibido.",9.8)
txt(x,224,"Con P=CLR=0, Q+ = D en ↑CLK.",9.8)
short_rule(x,235)
# 11
sec(x,255,11,"D de prueba (scan)")
txt(x,271,"El MUX elige el dato que se captura en ↑CLK.")
for yy,l in [(289,"D"),(302,"TI")]:
    txt(x+18,yy+3,l,9,'Bold',anchor='right');arrow((x+21,yy),(x+36,yy))
box(x+36,279,53,31,"MUX")
txt(x+39,291,'0',7);txt(x+39,304,'1',7)
arrow((x+63,325),(x+63,310));txt(x+63,334,'TE',8,'Bold',anchor='mid')
arrow((x+89,295),(x+143,295));box(x+143,284,59,22,"D ↑CLK")
arrow((x+202,295),(x+227,295));txt(x+231,298,'Q',9,'Bold')
mono(x,349,"D_FF = TE′·D + TE·TI")
txt(x,363,"TE=0 toma D. TE=1 toma TI. Usar P=CLR=0.")
txt(x,376,"En prueba se encadena Q → TI para cargar y leer bits.")
short_rule(x,389)
# 12
sec(x,410,12,"RS maestro/esclavo")
box(x+30,424,73,26,"RS · E=C")
box(x+155,424,73,26,"RS · E=C′")
for y,a,mid,b in [(431,'S','M','Q'),(444,'R','M′','Q′')]:
    txt(x+15,y+3,a,8.6,'Bold',anchor='right');arrow((x+18,y),(x+30,y))
    arrow((x+103,y),(x+155,y));txt(x+127,y-2,mid,7.6,'Reg',anchor='mid')
    arrow((x+228,y),(x+244,y));txt(x+246,y+3,b,8.7,'Bold')
txt(x,466,"En cada RS, E·S y E·R van al par NOR cruzado del 10.",9.4)
table(x,476,[["En ↓C · RS","00","01","10","11"],["Q+","Q","1","0","prohibido"]],[61,39,39,39,67])
txt(x,518,"Con RS=11, el maestro NOR queda en M=M′=0.",9.8)
txt(x,531,"Al caer C se liberan ambas entradas. Hay carrera",9.8)
txt(x,544,"y el esclavo puede terminar en 0 o en 1.",9.8)

# 13/14
x=x2
sec(x,72,13,"JK maestro/esclavo")
mono(x,91,"S = J·Q′     R = K·Q")
txt(x,107,"Realimentar Q y Q′ del esclavo al maestro del 12.")
txt(x,120,"Con J=K=1 se activa una sola rama. Q conmuta en ↓C.")
short_rule(x,133)
sec(x,154,14,"JK por flanco ascendente")
for yy,name in [(174,"J, Q′"),(197,"K′, Q")]:
    txt(x+30,yy+3,name,9,anchor='right');arrow((x+33,yy),(x+47,yy))
    box(x+47,yy-7,32,14,"AND",sz=8)
    path((x+79,yy),(x+94,yy),(x+94,182 if yy==174 else 190),(x+106,182 if yy==174 else 190))
box(x+106,177,27,19,"OR",sz=8)
arrow((x+133,186),(x+161,186));box(x+161,176,56,20,"D ↑CLK",sz=8.4)
arrow((x+217,186),(x+236,186));txt(x+239,189,"Q",9,'Bold')
mono(x,219,"D = J·Q′ + K′·Q")
caption(x,240,"Tabla y cronograma de los puntos 13 y 14")
table(x,247,[["JK","00","01","10","11"],["Q+","Q","0","1","Q′"]],[45,49,49,49,51])
wave(x,284,[('CLK','C'),('J','J'),('K','K'),('Q13','Q13'),('Q14','Q14')],pitch=12)
txt(x,352,"Q inicial = 0. Q13 cambia en ↓C y Q14 en ↑C.",9.6)
short_rule(x,367)
sec(x,388,15,"T con y sin habilitación")
txt(x,407,"Sin enable, U=T. Con enable E, U=E·T.")
mono(x,423,"Con D: D = Q XOR U     Con JK: J = K = U",8.5)
txt(x,439,"En ↑CLK, U=1 invierte Q y U=0 lo conserva.")
wave(x,454,[('CLK','CLK'),('T','T'),('E','E'),('Q','Q'),('Q(E)','Q(E)')],pitch=13)
txt(x,529,"Ambas salidas parten de 0. Q(E) usa habilitación.",9.4)

# Right column: registers.
x=x3
sec(x,72,16,"Registro paralelo de 4 bits")
txt(x,89,"Cuatro FF D con reloj común. Para cada bit i:")
txt(x,111,"Pi, RST′",9,'Bold');arrow((x+34,108),(x+51,108))
box(x+51,99,38,18,"AND")
arrow((x+89,108),(x+134,108));box(x+134,99,55,18,"D ↑CLK")
arrow((x+189,108),(x+222,108));txt(x+226,111,"Qi",9,'Bold')
txt(x,136,"En ↑CLK, RST=1 borra. RST=0 carga P3…P0.")
short_rule(x,150,239)
sec(x,170,17,"Registro de desplazamiento")
for i in range(4):
    left=x+19+i*50
    box(left,187,29,18,'D'+str(i),sz=8)
    if i<3:
        arrow((left+29,196),(left+50,196))
        txt(left+38,189,'Q'+str(i),7.2,anchor='mid')
txt(x,199,'SI',8.5,'Bold');arrow((x+8,196),(x+19,196))
arrow((x+198,196),(x+221,196));txt(x+224,199,'SO',8.5,'Bold')
txt(x,223,"SO=Q3. Aplicar RST′ con una AND a cada entrada D.",9.6)
txt(x,237,"Partiendo de 0000, cada ↑CLK ingresa un bit SI.")
wave(x,251,[('CLK','CLK'),('SI','SI'),('Q0','Q0'),('Q1','Q1'),('Q2','Q2'),('Q3','Q3')],width=239,pitch=11)
txt(x+26,329,"Q3…Q0",8,'Mono',anchor='right')
for i,word in enumerate(('0001','0010','0101','1011','0110')):
    txt(x+30+(i+.57)*208/5,329,word,8.2,'Mono',anchor='mid')
short_rule(x,342,239)
sec(x,363,18,"Desplazamiento y carga")
txt(x,381,"Repetir por bit. U0=SI y Ui=Q(i−1) para i=1…3.")
caption(x,400,"Carga síncrona")
txt(x,419,'Ui / Pi',8.5);arrow((x+25,416),(x+39,416))
box(x+39,407,35,18,'MUX',sz=8);arrow((x+74,416),(x+98,416))
box(x+98,407,43,18,'AND',sz=8);arrow((x+141,416),(x+160,416))
box(x+160,407,48,18,'D ↑CLK',sz=8);arrow((x+208,416),(x+226,416))
txt(x+229,419,'Qi',8)
txt(x+57,439,'LOAD',7.6,anchor='mid');arrow((x+57,432),(x+57,425))
txt(x+120,439,'RST′',7.6,anchor='mid');arrow((x+120,432),(x+120,425))
txt(x,455,"En ↑CLK, LOAD=1 carga Pi y LOAD=0 desplaza Ui.",9.6)
caption(x,477,"Carga asincrónica")
txt(x,494,"Usar el FF del 10. Conectar D=Ui y, por bit:",9.6)
mono(x,510,"P_i   = LOAD·Pi·RST′")
mono(x,524,"CLR_i = RST + LOAD·Pi′")
txt(x,541,"LOAD=1 carga sin flanco. RST tiene prioridad.",9.6)
line(22,560,W-22,560,light,.65)
txt(22,577,"Controles activos en 1. En 16–17 el reset es síncrono.",9,'Reg',muted)
txt(W-22,577,"GHDL verificó los puntos 10–15, incluidos ambos resultados de la carrera RS.",9,'Reg',muted,'right')
c.showPage();c.save()
