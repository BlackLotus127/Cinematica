function verificar_planejamento_rrr_robusto
% PAPEL DESTE ARQUIVO: Verificacao de desenvolvimento: Ramos, limites, refinamento e
% continuidade no planejamento RRR.
% SE O PROFESSOR PERGUNTAR: Testes verificam casos especificos; passar neles nao certifica todas
% as trajetorias nem colisao.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% VERIFICAR_PLANEJAMENTO_RRR_ROBUSTO Testa a camada usada pelo botao SIMULAR.
c=base();c.ombro='direito';c.cotovelo='acima';
a=planejar_rrr_robusto(c);
assert(isempty(a.indices_invalidos) && a.cfg.intervalos>c.intervalos,...
    'O caso de elo curto deve refinar automaticamente sem relaxar a protecao.');
conferirTarefa(a,c);
assert(all(strcmp({a.planejamento.tentativas.ombro},'direito')) && ...
    all(strcmp({a.planejamento.tentativas.cotovelo},'acima')),...
    'Busca automatica mudou um ramo imposto pelo usuario.');
c.maxIntervalosAutomaticos=100;b=planejar_rrr_robusto(c);
assert(~isempty(b.indices_invalidos) && b.cfg.intervalos==100,...
    'Esgotar o limite da busca nao pode aprovar descontinuidades.');
c=base();c.ombro='automatico';c.cotovelo='automatico';b=planejar_rrr_robusto(c);
assert(isempty(b.indices_invalidos) && numel(b.planejamento.tentativas)>1,...
    'Modo automatico nao explorou ramos da trajetoria completa.');
conferirTarefa(b,c);
assert(min(b.sigmaMinNormalizada)>=min(a.sigmaMinNormalizada)-1e-8,...
    'Busca automatica selecionou margem pior que o ramo viavel conhecido.');
% Excentricidades e escala: mesma tarefa geometrica normalizada.
for escala=[.5 1 2]
    c=base();c.l=[.1625;.4;.3922]*escala;c.lPulso=.06*escala;c.lEfetuador=.08*escala;
    c.e1=[0;.003;0]*escala;c.e2=[0;.01;0]*escala;c.e3=[.004;0;.003]*escala;
    c.eTCP=[.006;-.003;.004]*escala;
    c.plano.origem=c.plano.origem*escala;c.piF=[.45;-.05;0]*escala;c.pfF=[.44;-.04;0]*escala;
    c.eulerFinal=[.005;-.004;.008];c.intervalos=30;c.ombro='direito';c.cotovelo='acima';
    b=planejar_rrr_robusto(c);assert(isempty(b.indices_invalidos),'Busca falhou com offsets e escala %.1f.',escala);
    conferirTarefa(b,c);
    c.caminho='curva_interpolada';c.pontosF=[c.piF,[.445;-.047;0]*escala,c.pfF];
    curva=planejar_rrr_robusto(c);
    assert(isempty(curva.indices_invalidos),'Spline com offsets foi rejeitada na escala %.1f.',escala);
    conferirTarefa(curva,c);
end
% Falta de alcance e independente do ramo e nao se resolve aumentando N.
c=base();c.piF=[.35;-.05;0];c.pfF=[.15;.20;0];b=planejar_rrr_robusto(c);
assert(~isempty(b.diagnostico_alcance.indices_fora) && isscalar(b.planejamento.tentativas),...
    'Busca insistiu em caminho geometricamente fora da casca.');
% Uma singularidade alcancavel nao deve ser rotulada como falta de alcance.
c=base();c.lPulso=0;c.lEfetuador=0;c.qInicial=zeros(3,1);c.intervalos=10;
c.piF=[sum(c.l(2:3));0;0];c.pfF=c.piF;c.plano.origem=[0;0;c.l(1)];
c.eulerFinal=zeros(3,1);c.ombro='direito';c.cotovelo='acima';
b=planejar_rrr_robusto(c);
assert(isempty(b.diagnostico_alcance.indices_fora) && ~isempty(b.indices_mal_condicionados),...
    'Configuracao singular alcancavel nao recebeu alerta de condicionamento.');
fprintf('[OK] Planejamento RRR: refinamento, ramos, offsets, escala, busca limitada e diagnosticos.\n');
end

function conferirTarefa(out,c)
assert(max(out.erro_posicao)<3e-4 && max(out.erro_orientacao_rad)<5e-3,...
    'Planejamento robusto perdeu a pose pedida.');
assert(out.t(end)==c.tempo && isequal(out.cfg.piF,c.piF) && isequal(out.cfg.pfF,c.pfF) && ...
    isequal(out.cfg.eulerInicial,c.eulerInicial) && isequal(out.cfg.eulerFinal,c.eulerFinal),...
    'Busca modificou caminho, orientacao ou duracao.');
assert(max(max(abs(diff(out.q,1,2))))<=pi/4+1e-10,...
    'Planejamento robusto relaxou o passo angular.');
end

function c=base()
c=struct('tipo','Antropomorfico RRR','l',[.1625;.2;.3922],...
    'qInicial',[0;-1.48436847;2.129763],'qmin',-pi*ones(3,1),'qmax',pi*ones(3,1),...
    'e1',zeros(3,1),'e2',zeros(3,1),'e3',zeros(3,1),'eTCP',zeros(3,1),...
    'plano',struct('origem',[0;0;.30],'normal',[0;1;0],'x',[1;0;0]),...
    'mundo',struct('origemBase',zeros(3,1),'eulerBaseZYX',zeros(3,1),'min',[-2;-2;-1],'max',[2;2;2]),...
    'piF',[.45;-.05;0],'pfF',[.35;.20;0],'cF',[.4;.075;0],...
    'caminho','reta','perfil','quinta','tempo',10,'intervalos',100,...
    'lPulso',.06,'lEfetuador',.08,'eulerInicial',zeros(3,1),'eulerFinal',[.05;-.04;.08]);
end
