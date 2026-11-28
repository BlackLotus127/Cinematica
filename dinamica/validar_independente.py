"""Verificacao independente das derivacoes com SymPy, sem executar MATLAB."""
import sympy as S
q1,q2,v1,v2,a1,a2=S.symbols('q1 q2 v1 v2 a1 a2',real=True)
m,m1,m2,k,l,l1,l2,g=S.symbols('m m1 m2 k l l1 l2 g',positive=True)
I1,I2=S.symbols('I1 I2',positive=True)
half=S.Rational(1,2)

def check(n,q,v,acc,bodies,extra,ref):
    q,v,acc=map(S.Matrix,(q,v,acc)); K=0; P=extra
    for mass,pos,w,I in bodies:
        vel=pos.jacobian(q)*v
        K+=(mass*vel.dot(vel)+I*w*w)/2
        P+=mass*g*pos[1]
    L=K-P
    mom=S.Matrix([S.diff(L,x) for x in v])
    Q=mom.jacobian(q)*v+mom.jacobian(v)*acc-S.Matrix([S.diff(L,x) for x in q])
    Q=Q.subs({I1:m1*l1*l1/12,I2:m2*l2*l2/12})
    assert all(S.trigsimp(S.expand(x))==0 for x in Q-ref), (n,Q-ref)
    M=Q.jacobian(acc)
    assert all(S.simplify(x)==0 for x in M-M.T)
    print(f'Exemplo 4.{n}: derivacao por centros de massa = resposta do livro; M simetrica.')
    return Q

p=lambda x,y:S.Matrix([x,y])
check(1,[q1],[v1],[a1],[(m,p(q1,0),0,0)],k*q1**2/2,S.Matrix([m*a1+k*q1]))
check(2,[q1,q2],[v1,v2],[a1,a2],[(m1,p(q1,0),0,0),(m2,p(q1+l*S.sin(q2),-l*S.cos(q2)),v2,0)],k*q1**2/2+m2*g*l,S.Matrix([(m1+m2)*a1+m2*l*S.cos(q2)*a2-m2*l*S.sin(q2)*v2**2+k*q1,m2*l*S.cos(q2)*a1+m2*l*l*a2+m2*g*l*S.sin(q2)]))
for n in [3,4]:
    if n==3:
        p1=p(l1*S.sin(q1),-l1*S.cos(q1)); p2=p1+p(l2*S.sin(q1+q2),-l2*S.cos(q1+q2))
        bodies=[(m1,p1,v1,0),(m2,p2,v1+v2,0)]
        A=(m1+m2)*l1**2+m2*l2**2; B=m2*l1*l2; D=m2*l2**2
        G=S.Matrix([(m1+m2)*g*l1*S.sin(q1)+m2*g*l2*S.sin(q1+q2),m2*g*l2*S.sin(q1+q2)])
    else:
        end=p(l1*S.cos(q1),l1*S.sin(q1)); p2=end+p(l2*S.cos(q1+q2),l2*S.sin(q1+q2))/2
        bodies=[(m1,end/2,v1,I1),(m2,p2,v1+v2,I2)]
        A=m1*l1**2/3+m2*l1**2+m2*l2**2/3; B=m2*l1*l2/2; D=m2*l2**2/3
        G=S.Matrix([(m1/2+m2)*g*l1*S.cos(q1)+m2*g*l2*S.cos(q1+q2)/2,m2*g*l2*S.cos(q1+q2)/2])
    M=S.Matrix([[A+2*B*S.cos(q2),D+B*S.cos(q2)],[D+B*S.cos(q2),D]])
    h=S.Matrix([-B*S.sin(q2)*(2*v1*v2+v2*v2),B*S.sin(q2)*v1*v1])
    check(n,[q1,q2],[v1,v2],[a1,a2],bodies,0,M*S.Matrix([a1,a2])+h+G)
Q=check(5,[q1,q2],[v1,v2],[a1,a2],[(m1,p(l1*S.cos(q1),l1*S.sin(q1))/2,v1,I1),(m2,p(q2*S.cos(q1),q2*S.sin(q1)),v1,I2)],0,S.Matrix([(m1*l1*l1/3+m2*l2*l2/12+m2*q2*q2)*a1+2*m2*q2*v1*v2+(m1*g*l1/2+m2*g*q2)*S.cos(q1),m2*a2-m2*q2*v1*v1+m2*g*S.sin(q1)]))
print('Exemplo numerico 4.5:',Q.subs({q1:S.pi/6,q2:1.1,v1:0.7,v2:0.2,a1:0.3,a2:-0.1,m1:2,m2:1,l1:0.8,l2:0.6,g:9.81}).evalf())
