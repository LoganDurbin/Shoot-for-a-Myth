# Draws the basketball seam images used by src/client/BallVisual.luau
# (transparent PNGs, one per pair of opposite ball faces). Usage:
#   python tools/ball_seams.py <output folder>
# Upload the three PNGs as images and put their ids in BallVisual's SEAM_*.
import math, sys
from PIL import Image, ImageDraw
N=512; R=N/2; W=14
def img(): return Image.new("RGBA",(N,N),(0,0,0,0))
def px(x,y): return (R+x*R, R-y*R)
def poly(d, pts):
    d.line([px(x,y) for x,y in pts], fill=(20,14,10,255), width=W, joint="curve")
def arc(d, cx, bow):
    # side seam: from top to bottom near x=cx, bowing outward
    pts=[]
    for i in range(41):
        t=-0.95+1.9*i/40
        x=cx + bow*(1-t*t)
        pts.append((x,t*math.sqrt(max(0,1-cx*cx)) ))
    poly(d,pts)
# Front/Back: cross + two side arcs
a=img(); d=ImageDraw.Draw(a)
poly(d,[(0,-1),(0,1)]); poly(d,[(-1,0),(1,0)])
arc(d,0.72,0.1); arc(d,-0.72,-0.1)
a.save(sys.argv[1]+"/front.png")
# Left/Right: equator + ring
b=img(); d=ImageDraw.Draw(b)
poly(d,[(-1,0),(1,0)])
r=0.66
d.ellipse([R-r*R,R-r*R,R+r*R,R+r*R], outline=(20,14,10,255), width=W)
b.save(sys.argv[1]+"/side.png")
# Top/Bottom: meridian + two side arcs (seen edge-on)
c=img(); d=ImageDraw.Draw(c)
poly(d,[(0,-1),(0,1)])
arc(d,0.72,0.04); arc(d,-0.72,-0.04)
c.save(sys.argv[1]+"/top.png")
