import numpy as np
from scipy.integrate import solve_ivp
from scipy.optimize import brentq
B=np.array([[0,1.4,0,.8,0,.9],[1.4,2.2,.1,.7,.2,1.2],[2.2,2.7,.2,.55,.35,.95]])
axes=[np.unique(B[:,i:i+2]) for i in [0,2,4]]
from itertools import product
P=np.array(list(product(*axes))); idx={tuple(p):i for i,p in enumerate(P)}
occ={ijk for ijk in product(*(range(len(x)-1) for x in axes)) if np.any(np.all((np.array([np.mean(x[i:i+2]) for x,i in zip(axes,ijk)])>=B[:,::2])&(np.array([np.mean(x[i:i+2]) for x,i in zip(axes,ijk)])<=B[:,1::2]),axis=1))}
faces=np.array([[0,3,2,1],[4,5,6,7],[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7]])
nb=np.array([[0,0,-1],[0,0,1],[0,-1,0],[1,0,0],[0,1,0],[-1,0,0]])
T=[]
for ijk in sorted(occ):
 i,j,k=ijk; vv=np.array([[i,j,k],[i+1,j,k],[i+1,j+1,k],[i,j+1,k],[i,j,k+1],[i+1,j,k+1],[i+1,j+1,k+1],[i,j+1,k+1]])
 ids=np.array([idx[tuple(x[t] for x,t in zip(axes,u))] for u in vv])
 for f,d in zip(faces,nb):
  if tuple(np.array(ijk)+d) not in occ: T.extend([ids[f[[0,1,2]]],ids[f[[0,2,3]]]])
T=np.array(T); P=P[np.unique(T)] if False else P
anchor=(P.min(0)+P.max(0))/2; Q=P-anchor
N=np.cross(Q[T[:,1]]-Q[T[:,0]],Q[T[:,2]]-Q[T[:,0]])
C=np.sum(Q[T[:,0]]*N)/6
E=np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]); _,ids,counts=np.unique(np.sort(E,axis=1),axis=0,return_inverse=True,return_counts=True); assert np.all(counts==2) and np.all(np.bincount(ids,weights=np.where(E[:,0]<E[:,1],1,-1))==0)
def geom(n,h):
 hl=h-anchor@n; s=Q@n-hl; D=s[T]; dry=D>0; nd=dry.sum(1); flux=N@n/6; wet=nd==0; V=np.sum(D[wet].sum(1)*flux[wet]); W=0.; M=np.zeros(3); o=hl*n
 for j in range(3):
  k=(j+1)%3;l=(j+2)%3
  for count in (1,2):
   ids=np.where((nd==count)&(dry[:,j] if count==1 else ~dry[:,j]))[0]
   r,u,v=[Q[T[ids,t]] for t in (j,k,l)]; dr,du,dv=[D[ids,t] for t in (j,k,l)]
   t=dr/(dr-du);z=dr/(dr-dv);tb=-du/(dr-du);zb=-dv/(dr-dv)
   p=tb[:,None]*r+t[:,None]*u;q=zb[:,None]*r+z[:,None]*v
   if count==1: V+=np.sum(flux[ids]*(tb*(du+dv)+t*zb*dv))
   else: V+=np.sum(flux[ids]*dr*t*z);p,q=q,p
   a=p-o;b=q-o; w=np.cross(a,b)@n; W+=w.sum();M+=np.sum((a+b)*w[:,None],axis=0)
 A=W/2;c=anchor+o+M/(6*A) if A>0 else np.full(3,np.nan)
 if np.all(s>=0):V=0.
 elif np.all(s<=0):V=C
 return c,A,V
# independently clip footprints and integrate vertical depths

def clip(p,w,d):
 q=[]
 if len(p)==0:return np.empty((0,2))
 prev=p[-1]; fp=prev@w-d
 for cur in p:
  fc=cur@w-d
  if (fp<=0)!=(fc<=0):q.append(prev+fp/(fp-fc)*(cur-prev))
  if fc<=0:q.append(cur)
  prev=cur;fp=fc
 return np.array(q).reshape(-1,2)
def moments(p):
 if len(p)<3:return 0,np.zeros(2)
 q=p-p[0];r=np.roll(q,-1,axis=0);w=q[:,0]*r[:,1]-q[:,1]*r[:,0];s=w.sum()
 return (abs(s)/2,p[0]+np.sum((q+r)*w[:,None],axis=0)/(3*s)) if s else (0,np.zeros(2))
def exact(n,h):
 V=0;A=0;M=np.zeros(3)
 for x0,x1,y0,y1,z0,z1 in B:
  p=np.array([[x0,y0],[x1,y0],[x1,y1],[x0,y1]])
  for z,sign in [(z0,1),(z1,-1)]:
   a,c=moments(clip(p,n[:2],h-n[2]*z)); V+=sign*a*((h-c@n[:2])/n[2]-z)
  p=clip(clip(p,n[:2],h-n[2]*z0),-n[:2],n[2]*z1-h);a,c=moments(p); a/=n[2];A+=a;M+=a*np.r_[c,(h-c@n[:2])/n[2]]
 return M/A if A else np.full(3,np.nan),A,V

def normal(a,b):return np.array([-np.sin(b),np.cos(b)*np.sin(a),np.cos(b)*np.cos(a)])
def level(n,target):
 lo=min(Q@n)+anchor@n;hi=max(Q@n)+anchor@n;h=lo+(hi-lo)*target/C;tol=max(64*np.spacing(C),1e-9*min(target,C-target))
 for i in range(100):
  c,A,V=geom(n,h);r=V-target
  if abs(r)<=tol:return h,i+1
  if r<0:lo=h
  else:hi=h
  hn=h-r/A if A>0 else np.nan
  if not np.isfinite(hn) or not lo<hn<hi:hn=(lo+hi)/2
  if hn==h:break
  h=hn
 raise Exception('root failed')
print('triangles',len(T),'capacity',C)
rng=np.random.default_rng(42);errs=np.zeros(3)
for i in range(250):
 n=normal(*rng.uniform(-.78,.78,2));h=rng.uniform(min(P@n),max(P@n)); c,A,V=geom(n,h);ce,Ae,Ve=exact(n,h)
 errs=np.maximum(errs,[abs(V-Ve),abs(A-Ae),np.linalg.norm(c-ce) if A>1e-8 and Ae>1e-8 else 0])
print('geometry errors V A c',errs)
# horizontal plane at all vertices levels: right sided derivative
for h in axes[2]:
 c,A,V=geom(np.array([0,0,1]),h); ce,Ae,Ve=exact(np.array([0,0,1]),h+1e-9); assert abs(A-Ae)<1e-8 and abs(V-Ve)<1e-8,(h,A,Ae,V,Ve)
maxd=maxo=maxh=0;maxcalls=0
for deg in [(25,20),(-45,-45),(45,45),(-45,45),(45,-45),(0,0)]:
 angles=np.radians(deg);n=normal(*angles)
 for frac in [.001,.01,.1,.5,.9,.99,.999]:
  tar=frac*C;h0,_=level(np.array([0.,0.,1.]),tar);hd,calls=level(n,tar);maxcalls=max(maxcalls,calls); maxd=max(maxd,abs(exact(n,hd)[2]-tar))
  def rhs(t,h):
   a,b=angles*t;nn=normal(a,b);J=np.array([[0,-np.cos(b)],[np.cos(b)*np.cos(a),-np.sin(b)*np.sin(a)],[-np.cos(b)*np.sin(a),-np.sin(b)*np.cos(a)]]);c,A,V=geom(nn,h[0]);return [c@J@angles]
  sol=solve_ivp(rhs,[0,1],[h0],rtol=1e-9,atol=1e-10*np.linalg.norm(np.ptp(P,axis=0)),max_step=.025);assert sol.success
  ho=sol.y[0,-1];maxo=max(maxo,abs(exact(n,ho)[2]-tar));maxh=max(maxh,abs(ho-hd))
print('42 cases: max volume direct',maxd,'ODE',maxo,'max dh',maxh,'max direct calls',maxcalls)
