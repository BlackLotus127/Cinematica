"""Checks the factored recurrence against global energy/Christoffel references.
Independent numerical experiment; does not execute MATLAB symbolic code.
"""
import itertools
import numpy as np
from scipy.spatial.transform import Rotation
rng = np.random.default_rng(29762)
pairs = [(i, i) for i in range(6)] + list(itertools.combinations(range(6), 2))
def crossmat(v):
    x,y,z=v
    return np.array([[0,-z,y],[z,0,-x],[-y,x,0]])
def rot(axis,a):
    return Rotation.from_rotvec(np.eye(3)[axis]*a).as_matrix()
def product(A,B):
    return np.column_stack([np.cross(A[:,j],B[:,k]) if j==k else
        np.cross(A[:,j],B[:,k])+np.cross(A[:,k],B[:,j]) for j,k in pairs])
def topology(mode,q,tl):
    if mode=='integrado':
        axes=[2,1,1,0,1,0]
        return [rot(a,v) for a,v in zip(axes,q)], [np.eye(3)[a] for a in axes]
    alphas=[np.pi/2,0,0,-np.pi/2,np.pi/2,0]
    S=np.array([[0,0,1],[0,1,0],[-1,0,0]])
    return [(S if i==3 else np.eye(3))@rot(2,v)@rot(0,a) for i,(v,a) in enumerate(zip(q,alphas))], [np.array([0,np.sin(a),np.cos(a)]) for a in alphas]
def references(mode,q,tl,base,cm,mass,tensor,g):
    rel,axes=topology(mode,q,tl);R=base.copy();o=np.zeros(3);origins=[];zs=[];M=np.zeros((6,6));G=np.zeros(6)
    for i in range(6):
        origins.append(o.copy());R=R@rel[i];zs.append(R@axes[i]);o=o+R@tl[i]
        point=o+R@cm[i];J=np.zeros((3,6));W=J.copy()
        for j in range(i+1):
            J[:,j]=np.cross(zs[j],point-origins[j]);W[:,j]=zs[j]
        M+=mass[i]*J.T@J+W.T@R@tensor[i]@R.T@W;G-=J.T@(mass[i]*g)
    return M,G
worst=0
for mode in ['canonico','integrado']:
    for case in range(25):
        q=rng.uniform(-2,2,6);v=rng.normal(size=6);cm=rng.uniform(-.08,.08,(6,3));mass=rng.uniform(.1,3,6);g=rng.normal(size=3)*5
        base=Rotation.random(random_state=rng).as_matrix();tensor=[]
        for _ in range(6):
            A=rng.normal(size=(3,3))*.08;tensor.append(A@A.T+np.eye(3)*.02)
        tl=np.zeros((6,3));tl[:3]=rng.uniform(-.05,.05,(3,3));tl[0,2]+=.2;tl[1:3,0]+=.3
        if mode=='canonico':tl[:]=0;tl[0,1]=.2;tl[1:3,0]=.3
        rel,axes=topology(mode,q,tl);R=base.copy();W=np.zeros((3,6));J=W.copy();AA=np.zeros((3,21));OO=AA.copy();M=np.zeros((6,6));H=np.zeros((6,21));G=np.zeros(6)
        for i in range(6):
            Rt=rel[i];R=R@Rt;pre=Rt.T@W;S=np.zeros((3,6));S[:,i]=axes[i]
            J=Rt.T@J-crossmat(tl[i])@pre;J[:,i]+=np.cross(axes[i],tl[i]);W=pre+S
            Jc=J-crossmat(cm[i])@W
            AA=Rt.T@AA+product(pre,S)
            OO=Rt.T@OO-crossmat(tl[i])@AA+product(W,-crossmat(tl[i])@W)
            Ac=OO-crossmat(cm[i])@AA+product(W,-crossmat(cm[i])@W)
            H+=Jc.T@(mass[i]*Ac)+W.T@(tensor[i]@AA+product(W,tensor[i]@W))
            M+=mass[i]*Jc.T@Jc+W.T@tensor[i]@W;G-=Jc.T@(mass[i]*R.T@g)
        Mr,Gr=references(mode,q,tl,base,cm,mass,tensor,g)
        dM=np.zeros((6,6,6));step=2e-5
        for k in range(6):
            e=np.eye(6)[k]*step
            dM[:,:,k]=(references(mode,q+e,tl,base,cm,mass,tensor,g)[0]-references(mode,q-e,tl,base,cm,mass,tensor,g)[0])/(2*step)
        C=np.zeros((6,6))
        for i,j,k in itertools.product(range(6),repeat=3):C[i,j]+=(dM[i,j,k]+dM[i,k,j]-dM[j,k,i])*v[k]/2
        Cf=np.zeros((6,6))
        for a,(j,k) in enumerate(pairs):
            if j==k:Cf[:,j]+=H[:,a]*v[j]
            else:Cf[:,j]+=H[:,a]*v[k]/2;Cf[:,k]+=H[:,a]*v[j]/2
        err=max(np.max(abs(M-Mr)),np.max(abs(G-Gr)),np.max(abs(C-Cf)),np.max(abs(C@v-H@np.array([v[j]*v[k] for j,k in pairs]))))
        worst=max(worst,err);assert err<2e-7,(mode,case,err)
print(f'RRR6: 50 random canonical/integrated cases; M/G/global energy, C/h/Christoffel. Maximum error {worst:.3g}.')
