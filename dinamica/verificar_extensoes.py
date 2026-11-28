"""Verifica algebra das extensoes, sem executar os arquivos MATLAB."""
import sympy as S
q1,q2,v1,v2,b1,b2,Fx,Fy,Mz,l,l1,l2,m2=S.symbols('q1 q2 v1 v2 b1 b2 Fx Fy Mz l l1 l2 m2',real=True)
models=[([q1],[v1],S.Matrix([0]),S.Matrix([q1,0]),S.Integer(0)),
([q1,q2],[v1,v2],S.Matrix([-m2*l*S.sin(q2)*v2**2,0]),S.Matrix([q1+l*S.sin(q2),-l*S.cos(q2)]),q2)]
for n in (3,4):
 B=m2*l1*l2/(1 if n==3 else 2)
 h=S.Matrix([-B*S.sin(q2)*(2*v1*v2+v2**2),B*S.sin(q2)*v1**2])
 pos=S.Matrix([l1*S.sin(q1)+l2*S.sin(q1+q2),-l1*S.cos(q1)-l2*S.cos(q1+q2)]) if n==3 else S.Matrix([l1*S.cos(q1)+l2*S.cos(q1+q2),l1*S.sin(q1)+l2*S.sin(q1+q2)])
 models.append(([q1,q2],[v1,v2],h,pos,q1+q2))
models.append(([q1,q2],[v1,v2],S.Matrix([2*m2*q2*v1*v2,-m2*q2*v1**2]),S.Matrix([(q2+l2/2)*S.cos(q1),(q2+l2/2)*S.sin(q1)]),q1))
for n,(q,v,h,pos,ang) in enumerate(models,1):
 q=S.Matrix(q); v=S.Matrix(v); N=len(q); H1=S.zeros(N,1)
 for x in v: H1+=h.diff(x,2)*x*x/2
 H2=S.simplify(h-H1)
 assert all(S.expand(x)==0 for x in h-H1-H2)
 assert all(S.simplify(x)==0 for x in H2.subs({x:0 for x in v}))
 B=S.diag(*[b1,b2][:N]); R=(v.T*B*v)[0]/2
 D=S.Matrix([S.diff(R,x) for x in v]); assert D==B*v
 JL=pos.jacobian(q); JA=S.Matrix([ang]).jacobian(q); F=S.Matrix([Fx,Fy])
 Qext=JL.T*F+JA.T*S.Matrix([Mz])
 assert S.simplify((v.T*Qext)[0]-((JL*v).T*F)[0]-((JA*v)[0]*Mz))==0
 print(f'4.{n}: decomposicao H1/H2, Rayleigh e potencia das cargas: OK')
# Sinal do jacobiano da restricao do quadro.
beta=S.symbols('beta',real=True)
assert S.diff(-l*S.cos(beta),beta)==l*S.sin(beta)
print('Sinal de d(-l3*cos(beta))/d beta: +l3*sin(beta), confirmado.')
