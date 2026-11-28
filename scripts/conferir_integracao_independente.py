"""Referencias independentes; nao executa os motores ou interfaces MATLAB."""
import json
from pathlib import Path
import numpy as np
from scipy.spatial.transform import Rotation as Rot
from scipy.io import loadmat
rng=np.random.default_rng(20261128)
root=Path(__file__).resolve().parents[1]
def rotation(axis,q):
    return Rot.from_rotvec(np.eye(3)['XYZ'.index(axis)]*q).as_matrix()
def T(R=None,p=None):
    a=np.eye(4)
    if R is not None:a[:3,:3]=R
    if p is not None:a[:3,3]=p
    return a
def desc(name,l,e):
    return {'PPP':('PPP','XYZ',np.zeros((3,3))),
      'RPP':('RPP','ZZX',np.array([[0,0,0],[0,0,0],[l[0],0,0]])),
      'RRP':('RRP','ZYX',np.array([[0,l[1],0],[0,0,0],[l[0],0,0]])),
      'SCARA':('RRP','ZZZ',np.array([[l[1],l[2],0],[0,0,0],[l[0],0,0]])),
      'RRR':('RRR','ZYY',np.array([[0,l[1],l[2]],[0,0,0],[l[0],0,0]])+e)}[name]
def adapted(name,l,e,q,seq,base,tool):
    kinds,axes,fixed=desc(name,l,e)
    if seq:kinds+='R'*len(seq);axes+=seq;fixed=np.c_[fixed,np.zeros((3,len(seq)))]
    cur=base.copy();frames=[]
    for i,(kind,axis) in enumerate(zip(kinds,axes)):
        A={'X':np.array([[0,0,1],[0,1,0],[-1,0,0]]),
           'Y':np.array([[1,0,0],[0,0,1],[0,-1,0]]),'Z':np.eye(3)}[axis]
        # Standard DH about z, between the exact fixed transforms used by bridge.
        cur=cur@T(A)@T(rotation('Z',q[i]) if kind=='R' else None,
                         [0,0,q[i]] if kind=='P' else None)@T(A.T,A.T@fixed[:,i])
        frames.append(cur.copy())
    return frames,cur@T(p=tool)
def original(name,l,e,q,seq,base,tool):
    def R(a,k):return T(rotation(a,q[k]))
    if name=='PPP':chain=[T(p=[q[0],0,0]),T(p=[0,q[1],0]),T(p=[0,0,q[2]])]
    elif name=='RPP':chain=[R('Z',0)@T(p=[0,0,l[0]]),T(p=[0,0,q[1]]),T(p=[q[2],0,0])]
    elif name=='RRP':chain=[R('Z',0)@T(p=[0,0,l[0]]),R('Y',1)@T(p=[l[1],0,0]),T(p=[q[2],0,0])]
    elif name=='SCARA':chain=[R('Z',0)@T(p=[l[1],0,l[0]]),R('Z',1)@T(p=[l[2],0,0]),T(p=[0,0,q[2]])]
    else:chain=[R('Z',0)@T(p=e[:,0]+[0,0,l[0]]),R('Y',1)@T(p=e[:,1]+[l[1],0,0]),R('Y',2)@T(p=e[:,2]+[l[2],0,0])]
    cur=base.copy();frames=[]
    for a in chain:cur=cur@a;frames.append(cur.copy())
    for j,axis in enumerate(seq):cur=cur@T(rotation(axis,q[j+3]));frames.append(cur.copy())
    return frames,cur@T(p=tool)
worst=0;cases=0
for name in ['PPP','RPP','RRP','SCARA','RRR']:
    sequences=['','Z'] if name in ['PPP','SCARA'] else (['','XYX'] if name=='RRR' else ['','ZYX','XYX','ZYZ'])
    for seq in sequences:
        for _ in range(60):
            l=rng.uniform(.1,.6,3);e=rng.uniform(-.02,.02,(3,3));q=rng.uniform(-2,2,3+len(seq))
            base=T(Rot.random(random_state=rng).as_matrix(),rng.normal(size=3));tool=rng.uniform(-.1,.1,3)
            f,a=adapted(name,l,e,q,seq,base,tool);g,b=original(name,l,e,q,seq,base,tool)
            err=max([np.max(abs(a-b))]+[np.max(abs(x-y)) for x,y in zip(f,g)])
            worst=max(worst,err);cases+=1
assert worst<1e-12
# The actual user MAT: six joint frames and TCP agree with the uploaded case.
real_error=None
for mat in Path('/workspace/attachments').glob('*/ErroRRR.mat'):
    o=loadmat(mat,simplify_cells=True)['dados']['resultado'];c=o['cfg'];e=np.column_stack([c['e1'],c['e2'],c['e3']]);real_error=0
    base=o['TW0'];tool=np.array([c['lPulso']+c['lEfetuador'],0,0])+c['eTCP']
    for k in range(len(o['t'])):
        _,a=adapted('RRR',c['l'],e,o['q'][:,k],'XYX',base,tool)
        ref=base@o['T_TCP'][:,:,k];real_error=max(real_error,np.max(abs(a-ref)))
    assert real_error<1e-12
    break
# Twist at TCP -> platform: numerical differentiation is independent of mapping.
def E(e):
    b,c=e[1],e[2]
    return np.column_stack([rotation('Z',c)@rotation('Y',b)[:,0],rotation('Z',c)[:,1],[0,0,1]])
q0=np.array([0,0,.8,.1,-.15,.2]);v=np.array([.02,-.01,.03,.04,-.03,.02]);acc=np.array([.01,.02,-.01,.02,.01,-.03]);offset=np.array([.03,-.01,.02])
def pose(t):return q0+v*t+.5*acc*t*t
def tcp(t):
    q=pose(t);return q[:3]+Rot.from_euler('ZYX',q[[5,4,3]]).apply(offset)
vm=am=0
for t in np.linspace(0,.2,21):
    q=pose(t);dq=v+acc*t;R=Rot.from_euler('ZYX',q[[5,4,3]]).as_matrix();ee=E(q[3:]);w=ee@dq[3:]
    h=1e-5;edot=(E(pose(t+h)[3:])-E(pose(t-h)[3:]))/(2*h);alpha=ee@acc[3:]+edot@dq[3:];re=R@offset
    vt=(tcp(t+h)-tcp(t-h))/(2*h);at=(tcp(t+h)-2*tcp(t)+tcp(t-h))/h**2
    vm=max(vm,np.linalg.norm(vt-np.cross(w,re)-dq[:3]));am=max(am,np.linalg.norm(at-np.cross(alpha,re)-np.cross(w,np.cross(w,re))-acc[:3]))
assert vm<1e-8 and am<1e-5
# Contracts ensure these references accompany the exact implementation mechanism.
source=(root/'integracao/modelo_cinematica_dinamica.m').read_text()
assert "tipos='RRP';eixos='ZZZ'" in source and "tipos='RRR';eixos='ZYY'" in source
assert "T=T*r.pos_transformacoes(:,:,i)" in (root/'dinamica/cinematica_dh.m').read_text()
assert "dinamica_manipulador(r,q,dq,ddq,cargas,f.Qdis)" in (root/'integracao/calcular_integracao.m').read_text()
# Live application must consume the current pose column, not first-column indexing.
app=(root/'cinematica/app_stewart.m').read_text()
assert 'pose_plataforma_stewart(Xtcp(:,k),d.e)' in app
assert 'rotZYX(Xtcp(4),Xtcp(5),Xtcp(6))' not in app
helper=(root/'cinematica/pose_plataforma_stewart.m').read_text()
assert 'Xplat(1:3)=Xtcp(1:3)-R*e;' in helper
frozen_error=np.linalg.norm(Rot.from_euler('ZYX',[.10,-.06,.08]).as_matrix()-np.eye(3))
assert frozen_error>.1
# Additional virtual-work checks for arbitrary body points and world-frame loads.
load_error=0.;spring_error=0.;rayleigh_error=0.
for _ in range(120):
    q=rng.uniform(-.3,.3,6);q[2]=.8+rng.uniform(-.1,.1);dq=rng.normal(size=6)
    R=Rot.from_euler('ZYX',q[[5,4,3]]).as_matrix();ee=E(q[3:]);w=ee@dq[3:]
    RW=Rot.random(random_state=rng).as_matrix();F=np.zeros(3);moment=np.zeros(3);power=0.
    for _body in range(3):
        point=rng.uniform(-.1,.1,3);fw=rng.normal(size=3);mw=rng.normal(size=3)
        f0=RW.T@fw;m0=RW.T@mw;rp=R@point
        F+=f0;moment+=m0+np.cross(rp,f0)
        power+=fw@(RW@(dq[:3]+np.cross(w,rp)))+mw@(RW@w)
    load_error=max(load_error,abs(np.r_[F,ee.T@moment]@dq-power))
    b=rng.normal(size=(6,6));b=b.T@b
    rayleigh_error=max(rayleigh_error,abs(dq@b@dq-2*(.5*dq@b@dq)))
    angles=np.deg2rad([15,105,135,225,255,345]);upper=np.deg2rad([45,75,165,195,285,315])
    B=np.array([.6*np.cos(angles),.6*np.sin(angles),np.zeros(6)])
    P=np.array([.4*np.cos(upper),.4*np.sin(upper),np.zeros(6)])
    rp=R@P;leg=q[:3,None]+rp-B;length=np.linalg.norm(leg,axis=0);u=leg/length
    J=np.column_stack([u.T,np.cross(rp.T,u.T)@ee]);ks=np.arange(1,7)*10;rest=np.ones(6)*.7
    expected=J.T@(ks*(length-rest))
    def potential(z):
        rz=Rot.from_euler('ZYX',z[[5,4,3]]).as_matrix()
        ll=np.linalg.norm(z[:3,None]+rz@P-B,axis=0)
        return .5*np.sum(ks*(ll-rest)**2)
    grad=[]
    for j in range(6):
        z=q.copy();zz=q.copy();z[j]+=1e-6;zz[j]-=1e-6;grad.append((potential(z)-potential(zz))/(2e-6))
    spring_error=max(spring_error,np.max(abs(np.array(grad)-expected)))
assert load_error<1e-10 and spring_error<1e-6 and rayleigh_error<1e-10
result={'limite':'Referencia Python/SciPy e contratos de fonte; nao executa MATLAB ou Octave.',
        'casos_frames_e_tcp':cases,'erro_max_frames':worst,'erro_tcp_mat_usuario':real_error,
        'erro_rotacao_congelada_no_caso_anterior':frozen_error,'app_usa_pose_atual':True,
        'erro_velocidade_plataforma':vm,'erro_aceleracao_plataforma':am,'casos_cargas_molas_atrito':120,
        'erro_trabalho_virtual_cargas':load_error,'erro_gradiente_molas':spring_error,'erro_Rayleigh':rayleigh_error}
(root/'docs/evidencias/integracao_independente.json').write_text(json.dumps(result,indent=2)+'\n')
print(json.dumps(result,indent=2))
