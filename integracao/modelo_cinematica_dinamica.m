function r=modelo_cinematica_dinamica(c,n,f)
% Modelo serial EXATO do app cinematico, sem conversao para familia canonica.
% f: massas, cm LOCAL nos frames apos junta/elo, inercias no CM, g em W, B.
% Coordenadas q sao as originais SI; nenhuma troca de sinal e aplicada a elas.
l=c.l(:);e=zeros(3,3);
for i=1:3
 nome=sprintf('e%d',i);if isfield(c,nome),e(:,i)=c.(nome)(:);end
end
switch char(c.tipo)
 case 'Cartesiano PPP'
  tipos='PPP';eixos='XYZ';fixos=zeros(3,3);
 case 'Cilindrico RPP'
  tipos='RPP';eixos='ZZX';fixos=[0 0 0;0 0 0;l(1) 0 0];
 case 'Esferico RRP'
  tipos='RRP';eixos='ZYX';fixos=[0 l(2) 0;0 0 0;l(1) 0 0];
 case 'SCARA RRP'
  tipos='RRP';eixos='ZZZ';fixos=[l(2) l(3) 0;0 0 0;l(1) 0 0];
 case 'Antropomorfico RRR'
  tipos='RRR';eixos='ZYY';fixos=[0 l(2) l(3);0 0 0;l(1) 0 0]+e;
 otherwise,error('integracao:Modelo','Modelo serial desconhecido.');
end
assert(any(n==[3 4 6]),'Numero de juntas nao suportado.');
terminal=c.eTCP(:);
if n>3
 seq=regexprep(upper(char(c.sequenciaPulso)),'[^XYZ]','');
 assert(numel(seq)==n-3,'Sequencia do pulso incompativel com q.');
 tipos=[tipos repmat('R',1,n-3)];eixos=[eixos seq];
 fixos=[fixos zeros(3,n-3)];
 terminal=terminal+[c.lPulso+c.lEfetuador;0;0];
end
pre=repmat(eye(3),1,1,n);pos=repmat(eye(4),1,1,n);
for i=1:n
 switch eixos(i)
  case 'X',A=[0 0 1;0 1 0;-1 0 0];
  case 'Y',A=[1 0 0;0 0 1;0 -1 0];
  otherwise,A=eye(3);
 end
 pre(:,:,i)=A;
 % A * movimentoZ(q) * A' * translacao(fixo): eixo e frame originais.
 pos(:,:,i)=[A.' A.'*fixos(:,i);0 0 0 1];
end
R=rotacao_integrada(c.mundo.eulerBaseZYX);
r=struct('nome',['Integrado: ' char(c.tipo)],'tipo',tipos,'dh',zeros(n,4),...
 'sentido',ones(n,1),'massas',f.massas(:),'cm',f.cm,'inercias',f.inercias,...
 'gravidade',f.gravidade(:),'base',[R c.mundo.origemBase(:);0 0 0 1],...
 'ferramenta',[eye(3) terminal;0 0 0 1],'B',f.B,...
 'pre_rotacoes',pre,'pos_transformacoes',pos,'gl',n,'eixos_originais',eixos);
validar_robo_dh(r);
end
