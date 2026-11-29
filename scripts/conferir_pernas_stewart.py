"""Numerical references for the 12-body UPS model; does not execute MATLAB.
Compares analytic body Jacobians with differentiated rigid transforms, then
energy/Christoffel dynamics with independently assembled Newton-Euler forces.
"""
import json
from pathlib import Path
import numpy as np
rng=np.random.default_rng(291126)
H=1e-20
def skew(v):
 x,y,z=v
 return np.array([[0,-z,y],[z,0,-x],[-y,x,0]])
def rot(v):
 a,b,c=v
 return np.array([[np.cos(c),-np.sin(c),0],[np.sin(c),np.cos(c),0],[0,0,1]])@np.array([[np.cos(b),0,np.sin(b)],[0,1,0],[-np.sin(b),0,np.cos(b)]])@np.array([[1,0,0],[0,np.cos(a),-np.sin(a)],[0,np.sin(a),np.cos(a)]])
def geometry(p,q):
 R=rot(q[3:]);E=np.column_stack([rot([0,0,q[5]])@rot([0,q[4],0])[:,0],rot([0,0,q[5]])[:,1],[0,0,1]])
 rp=R@p['top'];pts=q[:3,None]+rp;vec=pts-p['base'];length=np.sqrt(np.sum(vec*vec,axis=0));u=vec/length
 J=np.array([np.r_[u[:,i],np.cross(rp[:,i],u[:,i])@E] for i in range(6)])
 return R,E,pts,length,u,J,rp
def bodies_transforms(p,q):
 R,E,pts,length,u,J,rp=geometry(p,q);bodies=[]
 for i in range(6):
  ref=p['refs'][i];v=ref.T@u[:,i];cb=np.sqrt(v[1]**2+v[2]**2);sa=-v[1]/cb;ca=v[2]/cb;sb=v[0]
  Rl=ref@np.array([[cb,0,sb],[sa*sb,ca,-sa*cb],[-ca*sb,sa,ca*cb]])
  for j in range(2):bodies.append(((p['base'][:,i] if j==0 else pts[:,i])+Rl@p['cm'][i,j],Rl))
 return bodies

def independent(p,q):
 # Differentiate positions/orientations; no analytic leg Jacobian formula.
 frames=bodies_transforms(p,q);jac=[(np.zeros((3,6)),np.zeros((3,6))) for _ in frames]
 for k in range(6):
  qc=q.astype(complex);qc[k]+=H*1j;pert=bodies_transforms(p,qc)
  for a,((pos,R),(zp,zR)) in enumerate(zip(frames,pert)):
   jac[a][0][:,k]=np.imag(zp)/H
   omega=(np.imag(zR)/H)@R.T;jac[a][1][:,k]=[omega[2,1],omega[0,2],omega[1,0]]
 return frames,jac

def analytic(p,q):
 R,E,pts,length,u,J,rp=geometry(p,q);dtype=np.result_type(q,float);M=np.zeros((6,6),dtype=dtype);G=np.zeros(6,dtype=dtype);P=0;records=[]
 for i in range(6):
  Jp=np.c_[np.eye(3),-skew(rp[:,i])@E];Ju=(np.eye(3)-np.outer(u[:,i],u[:,i]))@Jp/length[i]
  ref=p['refs'][i];v=ref.T@u[:,i];Jlocal=ref.T@Ju;cb=np.sqrt(v[1]**2+v[2]**2);sa=-v[1]/cb;ca=v[2]/cb;sb=v[0]
  Rl=ref@np.array([[cb,0,sb],[sa*sb,ca,-sa*cb],[-ca*sb,sa,ca*cb]])
  Ja=(-v[2]*Jlocal[1]+v[1]*Jlocal[2])/cb**2;Jb=Jlocal[0]/cb;W=np.outer(ref[:,0],Ja)+np.outer(ref@np.array([0,ca,sa]),Jb)
  for j in range(2):
   rc=Rl@p['cm'][i,j];Jv=-skew(rc)@W+(Jp if j else 0);pos=(p['base'][:,i] if j==0 else pts[:,i])+rc
   I=Rl@p['tensor'][i,j]@Rl.T;m=p['mass'][i,j]
   M+=m*Jv.T@Jv+W.T@I@W;G-=Jv.T@(m*p['g']);P-=m*p['g']@pos
   records.append((Jv,W,I,m))
 M+=J.T@np.diag(p['mu'])@J
 return M,G,P,records,J,length

angles=np.deg2rad([15,105,135,225,255,345]);topangles=np.deg2rad([45,75,165,195,285,315])
p=dict(base=np.array([.6*np.cos(angles),.6*np.sin(angles),np.zeros(6)]),top=np.array([.4*np.cos(topangles),.4*np.sin(topangles),np.zeros(6)]))
worstJ=worstM=worstNE=worstG=worstC=0
for case in range(24):
 p.update(refs=np.array([rot(rng.uniform(-.25,.25,3)) for _ in range(6)]),cm=rng.uniform(-.02,.02,(6,2,3)),mass=rng.uniform(.1,1.5,(6,2)),g=rng.uniform(-5,5,3),mu=rng.uniform(0,2,6))
 p['cm'][:,0,2]=.17;p['cm'][:,1,2]=-.13
 p['tensor']=np.zeros((6,2,3,3))
 for i in range(6):
  for j in range(2):
   A=rot(rng.normal(size=3));p['tensor'][i,j]=A@np.diag([.0003,.002,.0022])@A.T
 q=np.r_[rng.uniform(-.1,.1,2),rng.uniform(.7,.95),rng.uniform(-.2,.2,3)];vel=rng.uniform(-.3,.3,6);acc=rng.uniform(-.3,.3,6)
 M,G,P,records,J,length=analytic(p,q);frames,jac=independent(p,q);Mr=J.T@np.diag(p['mu'])@J;Gr=np.zeros(6)
 for a,((pos,R),(Jr,Wr),(_,_,_,m)) in enumerate(zip(frames,jac,records)):
  I=R@p['tensor'][a//2,a%2]@R.T;Mr+=m*Jr.T@Jr+Wr.T@I@Wr;Gr-=Jr.T@(m*p['g'])
  worstJ=max(worstJ,np.max(abs(Jr-records[a][0])),np.max(abs(Wr-records[a][1])))
 worstM=max(worstM,np.max(abs(M-Mr)));worstG=max(worstG,np.max(abs(G-Gr)))
 dM=np.empty((6,6,6));grad=np.empty(6);step=2e-5
 for k in range(6):
  qc=q.astype(complex);qc[k]+=H*1j;dM[:,:,k]=np.imag(analytic(p,qc)[0])/H
  e=np.eye(6)[k]*step;grad[k]=(analytic(p,q+e)[2]-analytic(p,q-e)[2])/(2*step)
 worstG=max(worstG,np.max(abs(G-grad)))
 C=np.zeros((6,6))
 for i in range(6):
  for j in range(6):
   for k in range(6):C[i,j]+=(dM[i,j,k]+dM[i,k,j]-dM[j,k,i])*vel[k]/2
 Mdot=np.einsum('ijk,k->ij',dM,vel);worstC=max(worstC,np.max(abs((Mdot-2*C)+(Mdot-2*C).T)))
 plus,jplus=independent(p,q+step*vel);minus,jminus=independent(p,q-step*vel);Qne=np.zeros(6)
 for a,((pos,R),(Jr,Wr),(_,_,_,m)) in enumerate(zip(frames,jac,records)):
  dJ=(jplus[a][0]-jminus[a][0])/(2*step);dW=(jplus[a][1]-jminus[a][1])/(2*step)
  w=Wr@vel;alpha=Wr@acc+dW@vel;ac=Jr@acc+dJ@vel;I=R@p['tensor'][a//2,a%2]@R.T
  Qne+=Jr.T@(m*(ac-p['g']))+Wr.T@(I@alpha+np.cross(w,I@w))
 dJ=(analytic(p,q+step*vel)[4]-analytic(p,q-step*vel)[4])/(2*step)
 Qne+=J.T@(p['mu']*(J@acc+dJ@vel))
 worstNE=max(worstNE,np.max(abs(Qne-(M@acc+C@vel+G))))
assert worstJ<1e-12 and worstM<1e-12 and worstG<1e-7 and worstNE<1e-7 and worstC<1e-11
report=dict(limite='Referencia Python/NumPy; nao executa os arquivos MATLAB.',casos=24,erro_jacobianos=worstJ,erro_M=worstM,erro_G_gradiente_P=worstG,erro_NE_Christoffel=worstNE,erro_identidade_energia_C=worstC)
print(json.dumps(report,indent=2))
Path(__file__).resolve().parents[1].joinpath('docs/evidencias/pernas_stewart_independente.json').write_text(json.dumps(report,indent=2)+'\n')
