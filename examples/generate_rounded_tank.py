"""Generate a closed elliptical cylindrical tank with ellipsoidal endcaps (metres)."""
from math import sin, cos, pi, sqrt
from pathlib import Path


def geometry(nt=32, nc=8):
    if nt < 4 or nc < 2:
        raise ValueError('Insufficient angular resolution')
    # Axis x, cylindrical length 1.5 m, cap depth .6 m, radii .45/.50 m.
    p = [(0., 0., .5)]
    rings = []
    for i in range(1, nc+1):
        t = i*pi/(2*nc)
        rings.append((.6-.6*cos(t), sin(t)))
    for i in range(nc):
        t = i*pi/(2*nc)
        rings.append((2.1+.6*sin(t), cos(t)))
    for x, r in rings:
        for j in range(nt):
            t = 2*pi*j/nt
            p.append(tuple(round(v,9) for v in (x,.45*r*cos(t),.5+.5*r*sin(t))))
    right = len(p)
    p.append((2.7,0.,.5))
    f = []
    for j in range(nt):
        k=(j+1)%nt
        f.append((0,1+k,1+j))
    for i in range(len(rings)-1):
        a=1+i*nt; b=a+nt
        for j in range(nt):
            k=(j+1)%nt
            f.extend(((a+j,a+k,b+k),(a+j,b+k,b+j)))
    a=1+(len(rings)-1)*nt
    for j in range(nt):
        f.append((a+j,a+(j+1)%nt,right))
    return p,f


def write_stl(path):
    p,f=geometry()
    def fmt(x): return f'{0. if abs(x)<.5e-9 else x:.9f}'
    def vec(x): return ' '.join(map(fmt,x))
    lines=['solid rounded_tank']
    for face in f:
        a,b,c=(p[i] for i in face)
        u=[b[i]-a[i] for i in range(3)]; v=[c[i]-a[i] for i in range(3)]
        n=[u[(i+1)%3]*v[(i+2)%3]-u[(i+2)%3]*v[(i+1)%3] for i in range(3)]
        mag=sqrt(sum(x*x for x in n)); n=[x/mag for x in n]
        lines.extend(['  facet normal '+vec(n),'    outer loop',*['      vertex '+vec(q) for q in (a,b,c)],'    endloop','  endfacet'])
    lines.append('endsolid rounded_tank')
    Path(path).write_text('\n'.join(lines)+'\n',encoding='ascii')


if __name__ == '__main__':
    write_stl(Path(__file__).with_name('rounded_tank.stl'))
