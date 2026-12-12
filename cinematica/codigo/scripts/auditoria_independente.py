"""Referencias numericas e contratos de fonte; NAO executa MATLAB nem sua GUI."""
from pathlib import Path
import hashlib
import json
import re
import numpy as np
from scipy.spatial.transform import Rotation
from scipy.optimize import least_squares

ROOT = Path(__file__).resolve().parents[1]
SAIDA = ROOT.parent / 'resultados'
SAIDA.mkdir(exist_ok=True)
rng = np.random.default_rng(127)
resultado = {"limite": "Conferencia independente; nao substitui MATLAB/checkcode/teste visual."}
fontes = {p.name: p.read_text(encoding="utf-8") for p in ROOT.glob("*.m")}
suite = fontes["verificar_simulador_robotica.m"]
lista = set(re.findall(r"'([A-Za-z_0-9]+\.m)'", suite.split("%% Codigo\n", 1)[1]))
assert lista == set(fontes), (set(fontes)-lista, lista-set(fontes))
for nome, codigo in fontes.items():
    funcao = re.search(r"^function\s+(?:(?:\[[^]]+\]|\w+)\s*=\s*)?(\w+)", codigo)
    declaracao = funcao or re.search(r"^classdef\s+(\w+)", codigo)
    assert declaracao and declaracao[1] == Path(nome).stem, nome
resultado["arquivos_m_cobertos_pelo_checkcode"] = len(fontes)
# Conferir as assercoes literais existentes evita outra regressao do proprio verificador.
mapa = {"abertas": "app_cadeias_abertas_com_pulso.m", "stewart": "app_stewart.m", "central": "app_simulador_robotica.m", "workspace": "visualizar_workspace.m"}
asserts = 0
padrao = r'''(~?)contains\((abertas|stewart|central|workspace),\s*(?:"([^"]*)"|'((?:[^']|'')*)')\)'''
for m in re.finditer(padrao, suite):
    literal = m[3] if m[3] is not None else m[4].replace("''", "'")
    presente = literal in fontes[mapa[m[2]]]
    assert presente != bool(m[1]), (m[2], literal)
    asserts += 1
resultado["contratos_literais_de_fonte"] = asserts
# Construtores invisiveis ate a conclusao; teste padrao nao dispara estresse.
for nome in ["app_simulador_robotica.m", "app_cadeias_abertas_com_pulso.m", "app_stewart.m", "visualizar_workspace.m"]:
    s = fontes[nome]
    assert "uifigure('Visible','off'" in s and "rethrow(ME)" in s and "registrar_erro_simulador" in s
layout = suite.split("%% Layout\n", 1)[1].split("%% Codigo\n", 1)[0]
assert layout.index("if ~incluirTesteGrafico,return,end") < layout.index("uifigure(")
# O modo padrao permanece sem GUI; true exercita agora tambem o app oculto.
prefixo = layout.split("if ~incluirTesteGrafico,return,end", 1)[0]
assert "timer(" not in layout and "uifigure(" not in prefixo
assert "app_cadeias_abertas_com_pulso(" not in prefixo
assert "app_cadeias_abertas_com_pulso('Com pulso (4/6 GL)',false)" in layout
assert "findall(fig,'Type','uipanel')" in fontes["JanelasRobotica.m"]
assert "BeingDeleted" not in fontes["JanelasRobotica.m"].split("%% fechar_janela_segura",1)[1].split("%%",1)[0]
for nome in ["app_cadeias_abertas_com_pulso.m", "app_stewart.m"]:
    assert "DeleteFcn=@quandoExcluir" in fontes[nome]
assert "setdiff(findall(groot" not in suite.split("%% Layout\n", 1)[1].split("%% Codigo\n", 1)[0]
resultado["contratos_inicializacao_e_teste_oculto"] = True
# C1 nas duas emendas do caminho RPR; aceleracao nao e presumida continua.
def rpr(Pi, Pf, C, s, fracao=.6):
    A = Pi+fracao*(C-Pi); B = Pf+fracao*(C-Pf)
    if s <= .3:
        return Pi+s/.3*(A-Pi), (A-Pi)/.3
    if s < .7:
        u = (s-.3)/.4
        return (1-u)**2*A+2*(1-u)*u*C+u*u*B, (2*(1-u)*(C-A)+2*u*(B-C))/.4
    return B+(s-.7)/.3*(Pf-B), (Pf-B)/.3
pior = 0.
for _ in range(1000):
    Pi, Pf, C = rng.uniform(-.5, .5, (3, 3)); Pi[2]=Pf[2]=C[2]=0
    for emenda in [.3,.7]:
        p0,v0=rpr(Pi,Pf,C,emenda-1e-8);p1,v1=rpr(Pi,Pf,C,emenda+1e-8)
        assert np.linalg.norm(p0-p1)<1e-6 and np.linalg.norm(v0-v1)<1e-6
        pior=max(pior,np.linalg.norm(v0-v1))
resultado["rpr"]={"casos":1000,"maior_diferenca_derivada_emenda":pior}
# RRR com offsets: composicao homogenea versus soma vetorial e Jacobiano geometrico.
def rot(eixo,a): return Rotation.from_rotvec(np.eye(3)["xyz".index(eixo)]*a).as_matrix()
def T(R=np.eye(3), p=np.zeros(3)):
    M=np.eye(4);M[:3,:3]=R;M[:3,3]=p;return M
def fk(q,l,e,d):
    M=T(rot('z',q[0]))@T(p=np.array([0,0,l[0]])+e[0])
    M=M@T(rot('y',q[1]))@T(p=np.array([l[1],0,0])+e[1])
    M=M@T(rot('y',q[2]))@T(p=np.array([l[2],0,0])+e[2])
    M=M@T(rot('x',q[3]))@T(rot('y',q[4]))@T(rot('x',q[5]))@T(p=d)
    return M
max_fk=0.; max_j=0.
for _ in range(200):
    q=rng.uniform(-2.5,2.5,6);l=rng.uniform(.15,.5,3);e=rng.uniform(-.02,.02,(3,3));d=np.array([.14,0,0])+rng.uniform(-.01,.01,3)
    R1=rot('z',q[0]);R2=R1@rot('y',q[1]);R3=R2@rot('y',q[2]);R4=R3@rot('x',q[3]);R5=R4@rot('y',q[4]);R6=R5@rot('x',q[5])
    p1=np.array([0,0,l[0]])+R1@e[0];p2=p1+R2@(np.array([l[1],0,0])+e[1]);p3=p2+R3@(np.array([l[2],0,0])+e[2]);p=p3+R6@d
    M=fk(q,l,e,d);max_fk=max(max_fk,np.linalg.norm(p-M[:3,3]));assert np.linalg.norm(M[:3,:3].T@M[:3,:3]-np.eye(3))<1e-12
    assert abs(np.linalg.det(M[:3,:3])-1)<1e-12
    axes=np.array([[0,0,1],R1[:,1],R2[:,1],R3[:,0],R4[:,1],R5[:,0]])
    origens=np.array([np.zeros(3),p1,p2,p3,p3,p3]);J=np.r_[np.cross(axes,p-origens).T,axes.T]
    Jn=np.zeros((6,6));h=1e-6
    for j in range(6):
        dq=np.eye(6)[j]*h;Mp=fk(q+dq,l,e,d);Mm=fk(q-dq,l,e,d)
        Jn[:3,j]=(Mp[:3,3]-Mm[:3,3])/(2*h);W=(Mp[:3,:3]-Mm[:3,:3])/(2*h)@M[:3,:3].T;Jn[3:,j]=[W[2,1],W[0,2],W[1,0]]
    max_j=max(max_j,np.max(np.abs(J-Jn)));assert np.max(np.abs(J-Jn))<1e-8
assert max_fk<1e-12
resultado["rrr_offsets"]={"casos":200,"erro_composicao":max_fk,"erro_jacobiano":max_j}
# Stewart: recuperacao independente pelas pernas, com TCP deslocado.
ab,ap=np.deg2rad([20,10]);aB=np.array([-ab,ab,2*np.pi/3-ab,2*np.pi/3+ab,4*np.pi/3-ab,4*np.pi/3+ab]);aP=np.array([np.pi/3-ap,np.pi/3+ap,np.pi-ap,np.pi+ap,5*np.pi/3-ap,5*np.pi/3+ap])
B=.4*np.c_[np.cos(aB),np.sin(aB),np.zeros(6)];P=.24*np.c_[np.cos(aP),np.sin(aP),np.zeros(6)];eTCP=np.array([.012,-.006,.008])
seed=np.array([-.077,-.066,.420,.005,-.004,.003]);pior_tcp=0.
for s in np.linspace(0,1,101):
    alvo=np.array([-.08+.176*s,-.064+.144*s,.416,.08*s,-.06*s,.1*s]);R=Rotation.from_euler('xyz',alvo[3:]).as_matrix();plat=alvo[:3]-R@eTCP;q=np.linalg.norm(plat+P@R.T-B,axis=1)
    assert np.all(q>=.28) and np.all(q<=.72)
    def residuo(X): return np.linalg.norm(X[:3]+P@Rotation.from_euler('xyz',X[3:]).as_matrix().T-B,axis=1)-q
    sol=least_squares(residuo,seed,gtol=1e-13,ftol=1e-13,xtol=1e-13)
    tcp=sol.x[:3]+Rotation.from_euler('xyz',sol.x[3:]).as_matrix()@eTCP
    err=np.linalg.norm(tcp-alvo[:3]);assert err<1e-7;pior_tcp=max(pior_tcp,err);seed=sol.x
resultado["stewart_referencia"]={"poses":101,"erro_tcp":pior_tcp,"metodo":"SciPy independente; nao executa DLS MATLAB"}
# Origens PPP: referencia fechada para JL_frames de base/juntas/TCP.
q=np.array([.2,-.1,.3]);e=np.array([.01,.02,.03]);ref=np.zeros((3,3,5));ref[:,:,1]=np.diag([1,0,0]);ref[:,:,2]=np.diag([1,1,0]);ref[:,:,3]=ref[:,:,4]=np.eye(3)
def pts(q): return np.array([[0,0,0],[q[0],0,0],[q[0],q[1],0],q,q+e]).T
for j in range(3):
    d=np.eye(3)[j]*1e-6;num=(pts(q+d)-pts(q-d))/(2e-6);assert np.max(np.abs(num-ref[:,j,:]))<1e-8
resultado["ppp_frames_referencia"] = True
# Referencia do agendamento grafico: atrasos nao obrigam exibir todas as amostras.
# Nao mede velocidade da GUI e nao executa timers MATLAB.
t=np.linspace(0,10,3201)
def agendar(instantes, proximo=1, retomada=0., velocidade=1., falha=None):
    exibidos=[]
    for decorrido in instantes:
        k=np.searchsorted(t,min(retomada+decorrido*velocidade,t[-1]),side="right")-1
        if k<proximo: continue
        if falha is not None and proximo<=falha<=k: k=falha
        exibidos.append(k);proximo=k+1
    return exibidos
exibidos=agendar(np.arange(.05,10.11,.05),falha=1234)
assert 1234 in exibidos and exibidos[-1]==3200
assert all(b>a for a,b in zip(exibidos,exibidos[1:])) and len(exibidos)<=202
# Pausa longa nao entra no novo relogio; retomada parte da pose exibida.
a=agendar([.05,.1,.8]);b=agendar([0,.05,.5,8,20],a[-1]+1,t[a[-1]],2.)
assert b[0]>a[-1] and b[-1]==3200
# A trilha mantem descontinuidades mesmo pulando quadros de apresentacao.
trilha=np.ones((3,len(t)));trilha[:,1200:1300]=np.nan
assert np.isnan(trilha[:,1200:1300]).all() and np.isfinite(trilha[:,:1200]).all()
resultado["agendamento_visual_referencia"]={"amostras_calculadas":len(t),"quadros_referencia":len(exibidos),"primeira_falha_e_final_preservados":True,"pausa_retomada":True,"limite":"Referencia Python; nao e benchmark MATLAB."}
# Derivadas extraidas da fonte MATLAB confrontadas com derivacao simbolica.
# Executa expressoes escalares em Python; nao executa o planejador MATLAB.
import sympy as sp
src=fontes['caminho_superficie.m']
uS,vS,aS,bS,cS,duS,dvS=sp.symbols('u v a b c du dv',real=True)
xEsfera=sp.Matrix([aS*sp.sin(vS)*sp.cos(uS),bS*sp.sin(vS)*sp.sin(uS),cS*sp.cos(vS)])
xToro=sp.Matrix([(aS+bS*sp.cos(vS))*sp.cos(uS),(aS+bS*sp.cos(vS))*sp.sin(uS),bS*sp.sin(vS)])
def operadorD(x): return x.diff(uS)*duS+x.diff(vS)*dvS
refs={nome:sp.lambdify((uS,vS,aS,bS,cS,duS,dvS),(x,operadorD(x),operadorD(operadorD(x))),'numpy') for nome,x in [('esferica',xEsfera),('toroidal',xToro)]}
trechoEsfera=src.split("if ismember(m.tipo,{'esfera','calota','elipsoide'})")[1].split("elseif strcmp(m.tipo,'toroide')")[0]
trechoToro=src.split("elseif strcmp(m.tipo,'toroide')")[1].split('\nelse')[0]
def lerVetor(trecho,nome,variaveis):
    expressao=re.search(r'\b'+nome+r'=\[([^\]]+)\]',trecho,re.S)[1].replace('...','')
    expressao=expressao.replace('^','**')
    for j in range(1,4): expressao=expressao.replace('x('+str(j)+')','x['+str(j-1)+']')
    return np.array([eval(item.strip(),{'__builtins__':{}},variaveis) for item in expressao.split(';')])
piorDer=0.;casosSuperficies=0
for familia,trecho in [('esferica',trechoEsfera),('toroidal',trechoToro)]:
    for _ in range(150):
        u,v=rng.uniform(-6,6),rng.uniform(.01,3.0);a,b,c=rng.uniform(.02,.2,3);du,dv=rng.uniform(-8,8,2)
        if familia=='toroidal':a=max(a,b)+.05
        vals=dict(u=u,v=v,a=a,b=b,c=c,du=du,dv=dv,sin=np.sin,cos=np.cos)
        ref=refs[familia](u,v,a,b,c,du,dv)
        if familia=='esferica':
            x=lerVetor(trecho,'x',vals);vals['x']=x
            normal=lerVetor(trecho,'n',vals);normal/=np.linalg.norm(normal)
        else:
            vals.update(A=a+b*np.cos(v),AD=-b*np.sin(v)*dv,ADD=-b*np.cos(v)*dv**2)
            # p adds m.centro; compare its relative coordinates from the reference.
            normal=lerVetor(trecho,'n',vals)
        dp=lerVetor(trecho,'dp',vals);ddp=lerVetor(trecho,'d2p',vals)
        err=max(np.linalg.norm(dp-np.asarray(ref[1]).ravel()),np.linalg.norm(ddp-np.asarray(ref[2]).ravel()))
        assert err<1e-10 and abs(normal@dp)<1e-10 and abs(np.linalg.norm(normal)-1)<1e-10
        piorDer=max(piorDer,err);casosSuperficies+=1
# Operador numerico de cinco pontos usado na superficie livre, nas bordas e interior.
for s in [0.,.2,.5,1.]:
    h=.001;base=min(max(s-2*h,0),1-4*h);nos=base+np.arange(5)*h;delta=(nos-s)/h
    V=np.vstack([delta**j for j in range(5)])
    w1=np.linalg.solve(V,[0,1,0,0,0])/h;w2=np.linalg.solve(V,[0,0,2,0,0])/h**2
    P=np.vstack([nos-s,nos-s,2*nos**2-2*s**2])
    assert np.linalg.norm(P@w1-[1,1,4*s])<1e-8 and np.linalg.norm(P@w2-[0,0,4])<1e-6
resultado['superficies_referencia']={'casos_derivadas_analiticas':casosSuperficies,'maior_diferenca_simbolica':piorDer,'derivadas_livres_bordas':True,'limite':'Expressoes extraidas e referencia SymPy/NumPy; nao executa MATLAB ou GUI.'}
# Dispatch e consumidores compartilham a geometria; nao ha formula espacial copiada na GUI.
for nome in ['planejar_cadeia_aberta_plano.m','planejar_antropomorfico_plano.m','planejar_manipuladores_6gl.m']:
    assert 'cfg.pontosF,cfg.superficie)' in fontes[nome] and 'out.normal_superficie_W=' in fontes[nome]
assert 'verificar_superficies;' in fontes['verificar_simulador_robotica.m']

# Caso comunicado pela usuaria: RRR 3 GL, Euler do plano 45 rad e 45 graus.
# Referencia geometrica NumPy; nao executa o solver/GUI MATLAB.
import csv
l=np.array([.1625,.425,.3922]);wrap=lambda q:(q+np.pi)%(2*np.pi)-np.pi
seed_r=.35;seed_h=l[0]-.35;seed_q3=np.arccos((seed_r**2+seed_h**2-l[1]**2-l[2]**2)/(2*l[1]*l[2]))
seed=np.array([0,np.arctan2(seed_h,seed_r)-np.arctan2(l[2]*np.sin(seed_q3),l[1]+l[2]*np.cos(seed_q3)),seed_q3])
def repro_rrr3(pitch,continuo,imposto=False,altura=.65):
    R=rot('y',pitch)@np.array([[1,0,0],[0,0,1],[0,-1,0]])
    anteriores=seed.copy();poses=[];alvos=[];falhas=[]
    for k,u in enumerate(np.linspace(0,1,101)):
        s=10*u**3-15*u**4+6*u**5;p=np.array([0,0,altura])+R@((1-s)*np.array([.35,-.05,0])+s*np.array([.15,.2,0]));alvos.append(p)
        r=np.hypot(p[0],p[1]);h=l[0]-p[2];co=(r*r+h*h-l[1]**2-l[2]**2)/(2*l[1]*l[2]);assert abs(co)<=1
        candidatos=[]
        for lado in ([1] if imposto else [1,-1]):
            for sinal in ([1] if imposto else [1,-1]):
                q1=np.arctan2(p[1],p[0])+(np.pi if lado==-1 else 0)
                q3=sinal*np.arccos(co);q2=np.arctan2(h,lado*r)-np.arctan2(l[2]*np.sin(q3),l[1]+l[2]*np.cos(q3))
                # No plano radial do ombro, o elo distal vai do cotovelo
                # (re,ze) ao alvo (lado*r,z). Intersecta a coluna em raio zero.
                re = l[1]*np.cos(q2)
                ze = l[0]-l[1]*np.sin(q2)
                dr = lado*r-re
                if continuo and abs(dr)>1e-12:
                    t = -re/dr
                    if 0<t<1 and 0<ze+t*(p[2]-ze)<l[0]:
                        continue
                candidatos.append(wrap(np.array([q1,q2,q3])))
        if not continuo:
            q = candidatos[0]
        elif not candidatos:
            falhas.append(k)
            q = anteriores.copy()
        else:
            q = min(candidatos,key=lambda v:np.linalg.norm(v-anteriores))
            if k and np.max(abs(q-anteriores))>np.pi/4:
                falhas.append(k)
                q = anteriores.copy()
        poses.append(q);anteriores=q
    Q=np.array(poses).T;PD=np.array(alvos).T
    P=np.column_stack([np.array([0,0,l[0]])+rot('z',q[0])@(rot('y',q[1])@np.array([l[1],0,0])+rot('y',q[1]+q[2])@np.array([l[2],0,0]))for q in Q.T])
    return Q,PD,P,falhas
rrr3={};linhasCSV=[]
for caso,pitch in [('45_graus',np.pi/4),('45_radianos',45.)]:
    velho,_,_,_=repro_rrr3(pitch,False);novo,PD,P,falhas=repro_rrr3(pitch,True)
    assert not falhas and np.max(abs(np.diff(novo)))<5*np.pi/180 and np.ptp(novo[0])<1e-10
    assert np.max(np.linalg.norm(P-PD,axis=0))<1e-12
    fixo,_,_,falhasFixas=repro_rrr3(pitch,True,True);assert falhasFixas
    assert np.max(abs(np.diff(fixo)))<=np.pi/4+1e-12
    rrr3[caso]={'passo_maximo_antes_graus':float(np.rad2deg(np.max(abs(np.diff(velho))))),'passo_maximo_depois_graus':float(np.rad2deg(np.max(abs(np.diff(novo))))),'erro_tcp_referencia_m':float(np.max(np.linalg.norm(P-PD,axis=0))),'primeira_reprovacao_ramo_imposto_indice_1based':falhasFixas[0]+1}
    baixo,alvos,_,rejeitados=repro_rrr3(pitch,True,altura=.30)
    k, = np.flatnonzero(np.diff(np.sign(alvos[0])))+1
    zCorte=np.interp(0,alvos[0,k-1:k+1][::-1],alvos[2,k-1:k+1][::-1])
    assert 0<zCorte<l[0] and k in rejeitados
    assert np.array_equal(baixo[:,rejeitados],baixo[:,np.asarray(rejeitados)-1])
    rrr3[caso].update(origem_livre_m=.65,origem_bloqueada_m=.30,altura_cruzamento_bloqueado_m=float(zCorte))
    for k,t in enumerate(np.linspace(0,10,101)):
        linhasCSV.append([caso,float(t),*np.rad2deg(velho[:,k]),*np.rad2deg(novo[:,k]),*PD[:,k]])
with (SAIDA/'rrr3_euler_referencia.csv').open('w',newline='',encoding='utf-8') as fcsv:
    w=csv.writer(fcsv);w.writerow(['caso','t_s','q1_antes_deg','q2_antes_deg','q3_antes_deg','q1_continuo_deg','q2_continuo_deg','q3_continuo_deg','x_alvo_m','y_alvo_m','z_alvo_m']);w.writerows(linhasCSV)
resultado['rrr3_euler_continuidade_referencia']={'casos':rrr3,'limite':'Referencia geometrica independente; nao executa solver ou interface MATLAB.'}

# Catalogos compartilham os mesmos percursos, mas os seletores sao disjuntos.
catalogo_fonte=fontes['catalogo_trajetorias.m']
def valores_catalogo(grupo):
    bloco=re.search(r"catalogo\."+grupo+r"\.valores=\{([^}]+)\}",catalogo_fonte,re.S)[1]
    return re.findall(r"'([^']+)'",bloco)
planos=valores_catalogo('plano');superficies=valores_catalogo('superficie')
assert len(planos)==12 and len(superficies)==5 and not set(planos)&set(superficies)
assert all(x.startswith('superficie_') for x in superficies)
implementados=set()
for m in re.finditer(r"case\s+(?:\{([^}]+)\}|'([^']+)')",fontes['caminho_plano.m']):
    implementados.update(re.findall(r"'([^']+)'",m[1]) if m[1] else [m[2]])
assert set(planos)<=implementados
for nome in ['app_cadeias_abertas_com_pulso.m','app_stewart.m']:
    assert "'ItemsData',catalogo.plano.valores" in fontes[nome]
    assert "camposSuperficie.tipo()" in fontes[nome] and "camposSuperficie.mostrar()" in fontes[nome]
assert "'ItemsData',catalogo.superficie.valores" in fontes['PaineisRobotica.m']
assert 'onCleanup(@()JanelasRobotica.fechar_janela_segura(janela))' in fontes['app_stewart.m']
resultado['separacao_plano_superficie_fonte']={'percursos_planares':len(planos),'superficies':len(superficies),'catalogos_disjuntos':True,'limite':'Conferencia de fonte; a interface e os testes MATLAB novos nao foram executados aqui.'}

# Dilatacao uniforme: referencia numerica independente das identidades temporais.
rt=fontes['retemporizar_trajetoria.m']
assert 'out.t=t(1)+(t-t(1))*fator' in rt
assert 'out.(nome)=out.(nome)/fator^2' in rt and 'out.jerk=out.jerk/fator^3' in rt
assert "'a_cm_W'" in rt and "'JdotL'" in rt and "'twist_W'" in rt
assert 'if ~op.ativo || ~valido,fator=1;end' in rt
for _ in range(500):
    tempo=np.linspace(0, rng.uniform(.5,10),101)
    velocidade=rng.uniform(.1,5,6);aceleracao=rng.uniform(.1,5,6)
    vl=rng.uniform(.1,3,6);al=rng.uniform(.1,3,6)
    condicao=rng.uniform(1,10000)
    fator=max(min(4,max(1,np.sqrt(condicao/100))),np.max(velocidade/vl),np.sqrt(np.max(aceleracao/al)),1)
    assert np.all(velocidade/fator<=vl*(1+1e-12)) and np.all(aceleracao/fator**2<=al*(1+1e-12))
    f=rng.uniform(.5,3);q=np.sin(f*tempo);v=f*np.cos(f*tempo);a=-f*f*q
    novo=tempo*fator
    assert np.max(np.abs(q-np.sin((f/fator)*novo)))<1e-12
    assert np.max(np.abs(v/fator-(f/fator)*np.cos((f/fator)*novo)))<1e-12
    assert np.max(np.abs(a/fator**2+(f/fator)**2*np.sin((f/fator)*novo)))<1e-12
for nome in ['app_cadeias_abertas_com_pulso.m','app_stewart.m']:
    assert 'retemporizar_trajetoria(' in fontes[nome] and 'propor_trajetoria(' in fontes[nome]
    assert "'Manter original'" in fontes[nome] and "'TarefaOriginal'" in fontes[nome]
    assert 'GeometriaWorkspace.poligono_plano_celula(' in fontes[nome]
assert "for ang=[pi/4 -pi/4 pi/2 -pi/2]" in fontes['propor_trajetoria.m']
assert "caminho='parabola'" in fontes['propor_trajetoria.m']
resultado['assistencia_referencia']={'dilatacoes_temporais':500,'limites_e_regra_cadeia':True,'integracao_fonte':True,'limite':'Referencia Python e contratos de fonte; nao executa MATLAB, busca de IK ou GUI.'}

# Novas escalas: referencias dimensionais nao importam limites industriais.
assert 'ref.l=[.30;.235;.275]' in fontes['referencias_bancada.m']
assert 'ref.qmin=[-.40;-.40;0];ref.qmax=[.40;.40;.50]' in fontes['referencias_bancada.m']
maior_passo=0
for tipo in ['PPP','SCARA']:
    for pulso in [False,True]:
        Q=[]
        for u in np.linspace(0,1,201):
            s=10*u**3-15*u**4+6*u**5
            p=(1-s)*np.array([.35,0,.35])+s*np.array([.15,0,.1])
            if pulso:
                d=np.array([.15 if tipo=='PPP' else .04,0,0])+np.array([.012,-.006,.008])
                p=p-rot('z',.12*s)@d
            if tipo=='PPP':
                q=p;lo=np.array([-.4,-.4,0]);hi=np.array([.4,.4,.5])
            else:
                l2,l3=.235,.275
                co=(p[0]**2+p[1]**2-l2*l2-l3*l3)/(2*l2*l3)
                assert abs(co)<=1
                q2=np.arccos(co)
                q=np.array([np.arctan2(p[1],p[0])-np.arctan2(l3*np.sin(q2),l2+l3*np.cos(q2)),q2,p[2]-.3])
                lo=np.array([-np.pi,-np.pi,-.25]);hi=np.array([np.pi,np.pi,.2])
            assert np.all(q>=lo-1e-12) and np.all(q<=hi+1e-12)
            Q.append(q)
        maior_passo=max(maior_passo,np.max(np.abs(np.diff(np.array(Q),axis=0))))
resultado['escalas_dimensionais_referencia']={'casos':4,'pontos_por_caso':201,'passo_maximo_referencia':float(maior_passo),'limite':'Referencia geometrica Python; cursos didaticos, nao certificacao industrial.'}

# Posicionamento por pixels logicos: referencias de resolucao/escala/origem.
posfonte=fontes['JanelasRobotica.m']
assert '.92*(area(3)-2*mx)' in posfonte and '.92*(area(4)-2*my)' in posfonte
casos_janelas=0
for w,h in [(320,240),(640,480),(800,600),(1366,768),(1920,1080),(2560,1440),(3840,2160),(7680,4320),(3440,1440),(720,1280)]:
    for dpi in [1,1.25,1.5,2,3]:
        W,H=np.floor(np.array([w,h])/dpi)
        for x,y in [(1,1),(-W,1),(1,-H)]:
            for tw,th in [(1000,700),(1050,700),(10000,10000)]:
                mx=min(20,max(0,(W-1)/4));my=min(60,max(0,(H-1)/4))
                width=min(tw,.92*(W-2*mx));height=min(th,.92*(H-2*my))
                px=x+(W-width)/2;py=y+(H-height)/2
                assert 0<width<=tw and 0<height<=th and width<W and height<H
                assert x<=px and y<=py and px+width<=x+W and py+height<=y+H
                casos_janelas+=1
for nome in ['app_simulador_robotica.m','app_cadeias_abertas_com_pulso.m','app_stewart.m','visualizar_workspace.m']:
    assert "WindowState='maximized'" not in fontes[nome]
    assert "verLessThan('matlab','9.7')" in fontes[nome]
workspacefonte=fontes['visualizar_workspace.m']
assert 'JanelasRobotica.posicao_janela_segura([1050 700])' in workspacefonte and 'JanelasRobotica.area_rolavel_responsiva(fig,[1040 740])' in workspacefonte
assert 'canvas.SizeChangedFcn=' not in workspacefonte and "area.ColumnWidth={'6x','5x'}" in workspacefonte
assert "conferirPropriedades('matlab.ui.control.Label',{'WordWrap'})" in suite
resultado['janelas_resolucao_referencia']={'casos_geometricos':casos_janelas,'escalas':[1,1.25,1.5,2,3],'sem_maximizacao_automatica':True,'limite':'Simulacao geometrica Python e contratos de fonte; nao executa MATLAB/renderer, nao mede DPI ou viewport real.'}

# Arquiteturas 3 GL: FK independente vs Jacobiano geometrico e regra da cadeia.
maior_j=0.;maior_a=0.;casos_modelos=0
formas={
'PPP':"T01=Dx(q(1));T12=Dy(q(2));T23=Dz(q(3));",
'RPP':"T01=Rz(q(1))*Dz(l(1));T12=Dz(q(2));T23=Dx(q(3));",
'RRP':"T01=Rz(q(1))*Dz(l(1));T12=Ry(q(2))*Dx(l(2));T23=Dx(q(3));",
'SCARA':"T01=Rz(q(1))*Dz(l(1))*Dx(l(2));T12=Rz(q(2))*Dx(l(3));T23=Dz(q(3));"}
for formula in formas.values():
    assert formula in ''.join(fontes['fk_cadeia_aberta.m'].split())
for planejador in ['planejar_cadeia_aberta_plano.m', 'planejar_antropomorfico_plano.m', 'planejar_manipuladores_6gl.m']:
    assert '=fk_cadeia_aberta(' in fontes[planejador]
def modelo3(tipo,q,l,e):
    z=np.array([0.,0.,1.]);R1=rot('z',q[0]);y=R1[:,1]
    if tipo=='PPP':return q+e,np.eye(3)
    o=np.array([0.,0.,l[0]])
    if tipo=='RPP':
        p=o+np.array([0.,0.,q[1]])+R1@(np.array([q[2],0.,0.])+e)
        return p,np.column_stack((np.cross(z,p-o),z,R1[:,0]))
    if tipo=='RRP':
        R2=R1@rot('y',q[1]);p=o+R2@(np.array([l[1]+q[2],0.,0.])+e)
        return p,np.column_stack((np.cross(z,p-o),np.cross(y,p-o),R2[:,0]))
    o2=o+R1@np.array([l[1],0.,0.]);R2=R1@rot('z',q[1]);p=o2+R2@(np.array([l[2],0.,q[2]])+e)
    return p,np.column_stack((np.cross(z,p-o),np.cross(z,p-o2),z))
for tipo in formas:
    for _ in range(200):
        q=rng.uniform(-2,2,3);l=rng.uniform(.15,1,3);e=rng.uniform(-.05,.05,3)
        dq=rng.uniform(-2,2,3);ddq=rng.uniform(-2,2,3);h=1e-4
        p,J=modelo3(tipo,q,l,e);Jn=np.zeros((3,3))
        for j in range(3):
            v=np.eye(3)[j]*1e-6;Jn[:,j]=(modelo3(tipo,q+v,l,e)[0]-modelo3(tipo,q-v,l,e)[0])/2e-6
        erro=np.max(np.abs(J-Jn));maior_j=max(maior_j,erro);assert erro<1e-8
        Jdot=(modelo3(tipo,q+h*dq,l,e)[1]-modelo3(tipo,q-h*dq,l,e)[1])/(2*h)
        pp=modelo3(tipo,q+h*dq+.5*h*h*ddq,l,e)[0];pm=modelo3(tipo,q-h*dq+.5*h*h*ddq,l,e)[0]
        erro=np.max(np.abs(J@ddq+Jdot@dq-(pp-2*p+pm)/(h*h)))
        maior_a=max(maior_a,erro);assert erro<2e-6
        casos_modelos+=1
resultado['arquiteturas_3gl_referencia']={'casos':casos_modelos,'erro_jacobiano':maior_j,'erro_aceleracao':maior_a,'limite':'Referencias geometricas Python com contratos de formulas da fonte; nao executa planejadores MATLAB.'}
# SO3 compartilhado: rotacao minima e derivadas angulares sem diferenciar Euler.
assert 'R=interpolar_orientacao(Ri,Rf,s)' in fontes['planejar_manipuladores_6gl.m']
assert 'wSS*SD(k)^2+wS*SDD(k)' in fontes['app_stewart.m']
assert 'XtcpW(4:6,k)=eulerZYX(d.RW0*rotZYX' in fontes['app_stewart.m']
assert "dE=[-sin(psi)*delta(3)*cos(theta)-cos(psi)*sin(theta)*delta(2)" in fontes['interpolar_orientacao.m']
max_angular=0.
for _ in range(200):
    Ri=Rotation.random(random_state=rng).as_matrix();Rf=Rotation.random(random_state=rng).as_matrix();s=rng.uniform(.01,.99);h=1e-6
    rv=Rotation.from_matrix(Ri.T@Rf).as_rotvec()
    R=Ri@Rotation.from_rotvec(s*rv).as_matrix();Rp=Ri@Rotation.from_rotvec((s+h)*rv).as_matrix();Rm=Ri@Rotation.from_rotvec((s-h)*rv).as_matrix()
    W=(Rp-Rm)/(2*h)@R.T;w=np.array([W[2,1],W[0,2],W[1,0]])
    erro=np.linalg.norm(w-Ri@rv);max_angular=max(max_angular,erro);assert erro<1e-8
    e0=rng.uniform(-2,2,3);ef=rng.uniform(-2,2,3);delta=ef-e0
    def E(e):
        th,ps=e[1],e[2];return np.array([[np.cos(ps)*np.cos(th),-np.sin(ps),0],[np.sin(ps)*np.cos(th),np.cos(ps),0],[-np.sin(th),0,1]])
    ee=e0+s*delta;th,ps=ee[1:];dt,dp=delta[1:]
    dE=np.array([[-np.sin(ps)*dp*np.cos(th)-np.cos(ps)*np.sin(th)*dt,-np.cos(ps)*dp,0],[np.cos(ps)*dp*np.cos(th)-np.sin(ps)*np.sin(th)*dt,-np.sin(ps)*dp,0],[-np.cos(th)*dt,0,0]])
    assert np.linalg.norm(dE@delta-(E(ee+h*delta)@delta-E(ee-h*delta)@delta)/(2*h))<1e-8
rv=Rotation.from_matrix(rot('z',np.deg2rad(179)).T@rot('z',np.deg2rad(-179))).as_rotvec()
assert abs(np.linalg.norm(rv)-np.deg2rad(2))<1e-12
for nome in ['app_stewart.m','app_cadeias_abertas_com_pulso.m']:
    assert 'resumo_validacao(' in fontes[nome] and 'manterAviso();' in fontes[nome]
assert 'Areal(:,k)=JL(:,:,k)*DDQ(:,k)+JdotL(:,:,k)*DQ(:,k)' in fontes['planejar_cadeia_aberta_plano.m']
assert 'q=qAnterior;rejeitada(k)=true' in fontes['planejar_cadeia_aberta_plano.m']
resultado['orientacao_e_avisos_referencia']={'rotacoes_so3':200,'erro_angular':max_angular,'corte_pi_graus':2,'aceleracao_euler':True,'avisos_persistentes_fonte':True,'limite':'Referencia SciPy e contratos de fonte; nao executa GUI ou timers MATLAB.'}

def conferir_fundamentos_livro():
    # Referencias independentes. Nao executa MATLAB; valida as formulacoes.
    import sympy as sp
    q1,q2,q3,a,b,h=sp.symbols('q1 q2 q3 a b h', real=True)
    rho=a*sp.cos(q2)+b*sp.cos(q2+q3)
    p=sp.Matrix([sp.cos(q1)*rho,sp.sin(q1)*rho,h-a*sp.sin(q2)-b*sp.sin(q2+q3)])
    assert sp.simplify(sp.expand_trig(p.jacobian([q1,q2,q3]).det()-a*b*sp.sin(q3)*rho))==0
    rr=a+q3;p=sp.Matrix([rr*sp.cos(q1)*sp.cos(q2),rr*sp.sin(q1)*sp.cos(q2),h-rr*sp.sin(q2)])
    assert sp.trigsimp(p.jacobian([q1,q2,q3]).det()+rr**2*sp.cos(q2))==0
    def R(e,v):return Rotation.from_rotvec(np.eye(3)['XYZ'.index(e)]*v).as_matrix()
    def H(r=np.eye(3),v=np.zeros(3)):
        t=np.eye(4);t[:3,:3]=r;t[:3,3]=v;return t
    def rot4(e,v):return H(R(e,v))
    def trans(v):return H(v=np.array(v))
    rrng=np.random.default_rng(42);maxdh=maxj=0.;casos=0
    for tipo in range(5):
        for k in range(120):
            l=np.array([.3,.45,.35]);q=rrng.uniform(-1.5,1.5,3)
            if tipo==0:q=rrng.uniform(-.4,.4,3)
            if tipo in [1,2,3]:q[2]=rrng.uniform(.1,.4)
            off=rrng.uniform(-.02,.02,(3,3)) if tipo==4 and k%2 else np.zeros((3,3))
            seq='Z' if tipo in [0,3] else ('XYX' if tipo==4 else 'ZYX')
            qp=rrng.uniform(-2,2,len(seq));qt=np.r_[q,qp];d=rrng.uniform(-.02,.02,3)+[.14,0,0]
            def base(q):
                if tipo==0:
                    f1=trans([q[0],0,0]);f2=f1@trans([0,q[1],0]);t=f2@trans([0,0,q[2]])
                elif tipo==1:
                    f1=rot4('Z',q[0])@trans([0,0,l[0]]);f2=f1@trans([0,0,q[1]]);t=f2@trans([q[2],0,0])
                elif tipo==2:
                    f1=rot4('Z',q[0])@trans([0,0,l[0]]);f2=f1@rot4('Y',q[1])@trans([l[1],0,0]);t=f2@trans([q[2],0,0])
                elif tipo==3:
                    f1=rot4('Z',q[0])@trans([0,0,l[0]])@trans([l[1],0,0]);f2=f1@rot4('Z',q[1])@trans([l[2],0,0]);t=f2@trans([0,0,q[2]])
                else:
                    f1=rot4('Z',q[0])@trans([0,0,l[0]])@trans(off[0]);f2=f1@rot4('Y',q[1])@trans([l[1],0,0])@trans(off[1]);t=f2@rot4('Y',q[2])@trans([l[2],0,0])@trans(off[2])
                return t,f1,f2
            def forward(qt):
                t,_,_=base(qt[:3])
                for e,v in zip(seq,qt[3:]):t=t@rot4(e,v)
                return t@trans(d)
            tb,f1,f2=base(q);t=forward(qt);pt=t[:3,3];o=np.zeros((3,3));ex,ey,ez=np.eye(3)
            if tipo==0:axes=np.eye(3);mask=[0,0,0]
            elif tipo==1:axes=np.column_stack([ez,ez,f2[:3,:3]@ex]);mask=[1,0,0]
            elif tipo==2:
                axes=np.column_stack([ez,f1[:3,:3]@ey,f2[:3,:3]@ex]);mask=[1,1,0];o[:,1]=f1[:3,3]
            elif tipo==3:axes=np.column_stack([ez,ez,ez]);mask=[1,1,0];o[:,1]=f1[:3,3]
            else:
                axes=np.column_stack([ez,f1[:3,:3]@ey,f2[:3,:3]@ey]);mask=[1,1,1];o[:,1]=f1[:3,3];o[:,2]=f2[:3,3]
            J=np.zeros((6,len(qt)))
            for j in range(3):
                J[:3,j]=np.cross(axes[:,j],pt-o[:,j]) if mask[j] else axes[:,j]
                if mask[j]:J[3:,j]=axes[:,j]
            pre=tb[:3,:3]
            for j,e in enumerate(seq):
                axis=pre@np.eye(3)['XYZ'.index(e)];J[:3,j+3]=np.cross(axis,pt-tb[:3,3]);J[3:,j+3]=axis;pre=pre@R(e,qp[j])
            num=np.zeros_like(J);eps=1e-6
            for j in range(len(qt)):
                delta=np.eye(len(qt))[j]*eps;tp,tm=forward(qt+delta),forward(qt-delta)
                num[:3,j]=(tp[:3,3]-tm[:3,3])/(2*eps);W=((tp[:3,:3]-tm[:3,:3])/(2*eps))@t[:3,:3].T;num[3:,j]=[W[2,1],W[0,2],W[1,0]]
            maxj=max(maxj,float(np.max(abs(J-num))));assert np.max(abs(J-num))<2e-7
            if np.any(off):continue
            B=C=np.eye(4)
            if tipo==0:
                B=rot4('Y',np.pi/2);C=(B@rot4('X',-np.pi/2)@rot4('Z',np.pi/2)@rot4('X',-np.pi/2)).T
                tab=[[0,q[0],0,-np.pi/2],[np.pi/2,q[1],0,-np.pi/2],[0,q[2],0,0]]
            elif tipo==1:
                tab=[[q[0],l[0],0,0],[np.pi/2,q[1],0,np.pi/2],[0,q[2],0,0]];C=(rot4('Z',np.pi/2)@rot4('X',np.pi/2)).T
            elif tipo==2:
                tab=[[q[0],l[0],0,-np.pi/2],[q[1]+np.pi/2,0,0,np.pi/2],[0,l[1]+q[2],0,0]];C=rot4('Y',-np.pi/2)
            elif tipo==3:tab=[[q[0],l[0],l[1],0],[q[1],0,l[2],0],[0,q[2],0,0]]
            else:tab=[[q[0],l[0],0,-np.pi/2],[q[1],0,l[1],0],[q[2],0,l[2],np.pi/2]]
            D=B.copy()
            for theta,di,ai,alpha in tab:D=D@rot4('Z',theta)@trans([0,0,di])@trans([ai,0,0])@rot4('X',alpha)
            maxdh=max(maxdh,float(np.max(abs(D@C-tb))));assert np.max(abs(D@C-tb))<1e-12;casos+=1
    return {'determinantes_sympy':'RRR positivo; esferico negativo na convencao declarada','casos_jacobiano':600,'casos_dh':casos,'erro_max_jacobiano':maxj,'erro_max_dh':maxdh,'limite':'Referencia SymPy/NumPy/SciPy das formulacoes; nao executa MATLAB.'}
resultado['fundamentacao_capitulos']=conferir_fundamentos_livro()

manifesto={nome:hashlib.sha256((ROOT/nome).read_bytes()).hexdigest() for nome in sorted(fontes)}
(SAIDA/'auditoria_independente.json').write_text(json.dumps(resultado,indent=2,ensure_ascii=False)+'\n',encoding='utf-8')
(SAIDA/'manifesto_codigo_sha256.json').write_text(json.dumps(manifesto,indent=2)+'\n',encoding='utf-8')
print(json.dumps(resultado,indent=2,ensure_ascii=False))
