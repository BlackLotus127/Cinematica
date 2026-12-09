function verificar_superficies
% PAPEL DESTE ARQUIVO: Verificacao de desenvolvimento: Posicao, derivadas e normais das
% superficies contra referencias matematicas.
% SE O PROFESSOR PERGUNTAR: Testes verificam casos especificos; passar neles nao certifica todas
% as trajetorias nem colisao.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% VERIFICAR_SUPERFICIES Geometria, derivadas, normais e integracao sem GUI.
tipos={'esfera','calota','elipsoide','toroide','livre'};
c=struct('centro',[.3;.02;.01],'raios',[.06;.02;.04],...
    'uvInicial',[.2;.3],'uvFinal',[1.1;.8],'abertura',pi/3);
for i=1:numel(tipos)
    nome=['superficie_' tipos{i}];
    for s=linspace(.02,.98,15)
        [p,d,dd,n]=caminho_superficie(nome,c,s);h=1e-4;
        pm=caminho_superficie(nome,c,s-h);pp=caminho_superficie(nome,c,s+h);
        assert(norm(d-(pp-pm)/(2*h))<2e-6,'Derivada da superficie incorreta.');
        assert(norm(dd-(pp-2*p+pm)/h^2)<2e-5,'Segunda derivada da superficie incorreta.');
        assert(abs(norm(n)-1)<1e-10 && abs(dot(n,d))<1e-6,'Normal deve ser unitaria e perpendicular a tangente.');
        x=p-c.centro;
        if ismember(tipos{i},{'esfera','calota'})
            assert(abs(norm(x)-c.raios(1))<1e-12,'Ponto fora da esfera.');
        elseif strcmp(tipos{i},'elipsoide')
            assert(abs(sum((x./c.raios).^2)-1)<1e-10,'Ponto fora do elipsoide.');
        elseif strcmp(tipos{i},'toroide')
            assert(abs((hypot(x(1),x(2))-c.raios(1))^2+x(3)^2-c.raios(2)^2)<1e-12,'Ponto fora do toroide.');
        end
    end
    fechado=c;fechado.uvInicial=[0;.6];fechado.uvFinal=[2*pi;.6];
    p0=caminho_superficie(nome,fechado,0);p1=caminho_superficie(nome,fechado,1);
    assert(norm(p1-p0)<1e-10,'Volta parametrica nao fechou a posicao.');
    [~,~,~,~,M]=caminho_superficie(nome,c,.5);
    assert(isequal(size(M.X),[19 25]) && all(isfinite([M.X(:);M.Y(:);M.Z(:)])),'Malha invalida.');
end
% Expressao livre polinomial: verifica tambem diferencas unilaterais nas bordas.
f=struct('centro',[0;0;0],'uvInicial',[0;0],'uvFinal',[1;1],...
    'dominio',[0 1;0 1],'expressoes',{{'u','v','u^2+v^2'}});
for s=[0 .25 .5 1]
    [p,d,dd,n]=caminho_superficie('superficie_livre',f,s);
    assert(norm(p-[s;s;2*s^2])<1e-12 && norm(d-[1;1;4*s])<1e-7 && norm(dd-[0;0;4])<1e-5,...
        'Superficie livre polinomial ou derivadas nas bordas incorretas.');
    assert(abs(n.'*d)<1e-6,'Normal livre incorreta.');
end
cRuim=c;cRuim.raios=[.02;.03;.01];deveFalhar(@()caminho_superficie('superficie_toroide',cRuim,.5));
cRuim=c;cRuim.uvFinal=[1;2];deveFalhar(@()caminho_superficie('superficie_calota',cRuim,.5));
fRuim=f;fRuim.expressoes={'u','2*u','0'};deveFalhar(@()caminho_superficie('superficie_livre',fRuim,.5));
fRuim=f;fRuim.expressoes={'system(u)','v','0'};deveFalhar(@()caminho_superficie('superficie_livre',fRuim,.5));
fRuim=f;fRuim.expressoes={'sqrt(-1)','v','u'};deveFalhar(@()caminho_superficie('superficie_livre',fRuim,.5));
fRuim=f;fRuim.uvFinal=[2;1];deveFalhar(@()caminho_superficie('superficie_livre',fRuim,.5));
% Nao enfraquece o contrato dos caminhos planares.
deveFalhar(@()caminho_plano('reta',[0;0;.1],[1;0;0],[0;0;0],.5,[]));
conferirPlanejadores(tipos);
fprintf('[OK] Superficies: cinco geometrias, derivadas, normais, malhas, rejeicoes e PPP 3/4 GL.\n');
end

function conferirPlanejadores(tipos)
cfg=struct('tipo','Cartesiano PPP','l',[0;0;0],'m',[1;1;1],...
    'eTCP',[.01;0;0],'qInicial',[.3;0;0],'qmin',[-1;-1;-1],'qmax',[1;1;1],...
    'piF',[0;0;0],'pfF',[0;0;0],'cF',[0;0;0],'pontosF',[],...
    'perfil','quinta','tempo',4,'intervalos',40,'limiarSingular',1e-5,'lambdaDLS',.02,...
    'plano',struct('origem',[0;0;.1],'normal',[.2;.3;1],'x',[1;0;0]),...
    'mundo',struct('origemBase',[.03;-.02;.05],'eulerBaseZYX',[.1;-.1;.2],'min',[-2;-2;-2],'max',[2;2;2]),...
    'qPulso0',0,'qPulsoMin',-pi,'qPulsoMax',pi,'eulerInicial',[0;0;.1],'eulerFinal',[0;0;.2],...
    'lPulso',.02,'lEfetuador',.03,'sequenciaPulso','Z');
for i=1:numel(tipos)
    cfg.caminho=['superficie_' tipos{i}];cfg.superficie=struct('uvInicial',[.2;.3],'uvFinal',[1.1;.8],'raios',[.05;.02;.03]);
    o=planejar_cadeia_aberta_plano(cfg);
    assert(isempty(o.indices_invalidos) && max(vecnorm(o.P_TCP_W-o.P_desejada_W))<1e-6,'PPP 3 GL nao reproduziu superficie.');
    p=planejar_manipuladores_6gl(cfg);
    assert(isempty(p.indices_invalidos) && max(p.erro_posicao)<1e-6,'PPP 4 GL nao reproduziu superficie.');
    assert(size(o.normal_superficie_W,2)==41 && all(abs(vecnorm(o.normal_superficie_W)-1)<1e-9),'Normais nao foram transformadas para W.');
end
cfg.caminho='superficie_esfera';cfg.superficie.centro=[5;0;0];o=planejar_cadeia_aberta_plano(cfg);
assert(~isempty(o.indices_invalidos),'Superficie fora de alcance/limites foi aprovada.');
end

function deveFalhar(f)
falhou=false;
try
    f();
catch
    falhou=true;
end
assert(falhou,'Entrada invalida aceita.');
end
