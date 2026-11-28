"""Regenerate the Codly SVG logo files. Needs fonttools. Usage: python3 build_logo.py"""
import math, os
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
here=os.path.dirname(os.path.abspath(__file__))
f=TTFont(os.path.join(here,'fonts','Montserrat-Bold.ttf'));gs=f.getGlyphSet();cmap=f.getBestCmap()
def word(t,size,x0,base,track=0):
    s=size/f['head'].unitsPerEm;x=x0;out=[]
    for ch in t:
        g=cmap[ord(ch)];p=SVGPathPen(gs,lambda v:f"{v:.1f}")
        gs[g].draw(TransformPen(p,(s,0,0,-s,x,base)));out.append(p.getCommands());x+=gs[g].width*s+track
    return ''.join(out),x
cx,cy=122,128;a=math.radians(40)
def ring(R,r,cx=cx,cy=cy):
    ox,oy=R*math.cos(a),R*math.sin(a);ix,iy=r*math.cos(a),r*math.sin(a);F=lambda v:f"{v:.1f}"
    return f"M{F(cx+ox)} {F(cy-oy)}A{R} {R} 0 1 0 {F(cx+ox)} {F(cy+oy)}L{F(cx+ix)} {F(cy+iy)}A{r} {r} 0 1 1 {F(cx+ix)} {F(cy-iy)}Z"
circ=lambda r:f"M{cx-r} {cy}a{r} {r} 0 1 0 {2*r} 0a{r} {r} 0 1 0 {-2*r} 0Z"
rings=ring(104,82)+ring(68,46);dot=circ(20)
rs=ring(110,76)+ring(60,28);dots=circ(18)
V,I,L2='#5B2EFF','#0F0B2E','#B8F34A'
def svg(w,h,b,t):return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}"><title>{t}</title>{b}</svg>\n'
W=lambda p,c:f'<path d="{p}" fill="{c}"/>'
def w(n,s):open(os.path.join(here,n),'w').write(s)
w('symbol.svg',svg(256,256,W(rings,V)+W(dot,I),'Codly symbol'))
w('symbol-on-dark.svg',svg(256,256,W(rings,'#FFFFFF')+W(dot,L2),'Codly symbol on dark'))
w('symbol-small.svg',svg(256,256,W(rs,V)+W(dots,I),'Codly symbol small'))
wp,xe=word('codly',138,270,168,-1)
w('lockup-horizontal.svg',svg(int(xe+8),256,W(rings,V)+W(dot,I)+W(wp,I),'Codly horizontal'))
w('lockup-horizontal-on-dark.svg',svg(int(xe+8),256,W(rings,'#FFFFFF')+W(dot,L2)+W(wp,'#FFFFFF'),'Codly horizontal on dark'))
wp2,xe2=word('codly',100,0,0,-1);wd=xe2+1;W2=int(max(256,wd)+40)
b=f'<g transform="translate({(W2-256)/2:.1f} 0)">'+W(rings,V)+W(dot,I)+'</g>'+f'<g transform="translate({(W2-wd)/2:.1f} 372)">'+W(wp2,I)+'</g>'
w('lockup-stacked.svg',svg(W2,410,b,'Codly stacked'))
