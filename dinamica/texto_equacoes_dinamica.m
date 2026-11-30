function texto = texto_equacoes_dinamica(out,campo,i,j,estilo,incluirDefinicoes)
% Representacao textual/LaTeX de um termo ou componente, sem substituir numeros.
if nargin<2,campo='Q';end
if nargin<3,i=0;end
if nargin<4,j=0;end
if nargin<5,estilo='texto';end
if nargin<6,incluirDefinicoes=false;end
s=out.s;
cab={out.nome;out.aviso;out.nota;''};
if strcmp(campo,'guia')
 linhas={'RESOLUCAO SIMBOLICA: todas as letras continuam livres.'; ...
 'Nao usa os numeros digitados no painel. Esta janela nao altera a resolucao numerica.'; ...
 'A equacao BASE e a do modelo sem atrito/carga adicional. Nos exemplos, coincide com o gabarito.'; ...
 'A equacao COMPLETA acrescenta b, Qdis e uma carga externa simbolicos no ponto indicado.'; ...
 '0, 1, 1/2, pi/2 etc. podem ser constantes da geometria/hipoteses; nao sao dados demonstrativos.'; ...
 'Selecione M, C, G etc. para ver as parcelas. Indices 0 mostram tudo; 1,2,... escolhem componentes.'; ...
 'Modelos grandes sao mantidos fatorados. Letras fisicas estao em Parametros; abreviacoes dependentes de q estao em Definicoes auxiliares.'; ...
 'Use Entenda os termos para distinguir junta, jacobiano e joule.';'';'VARIAVEIS DE ESTADO:'};
 for k=1:numel(s.q)
  un='rad';if out.tipo(k)=='P',un='m';end
  linhas{end+1}=sprintf('%s: posicao (%s); %s: velocidade (%s/s); %s: aceleracao (%s/s^2)', ...
   char(s.q(k)),un,char(s.dq(k)),un,char(s.ddq(k)),un); %#ok<AGROW>
 end
 expr=[];
elseif strcmp(campo,'definicoes')
 linhas={'DEFINICOES AUXILIARES (DEPENDENTES DE q, NAO SAO PARAMETROS LIVRES):';''};expr=[];
 if ~isfield(out,'auxiliares')||isempty(out.auxiliares.simbolos),linhas{end+1}='Este modelo nao usa abreviacoes auxiliares.';
 else
  au=out.auxiliares;
  ids=1:numel(au.simbolos);
  if i>0&&~incluirDefinicoes,assert(i<=numel(ids),'Definicao fora do intervalo.');ids=i;end
  definicoes=cell(3*numel(ids),1);
  for posicaoDef=1:numel(ids)
   k=ids(posicaoDef);baseDef=3*(posicaoDef-1);
   definicoes{baseDef+1}=[char(au.simbolos(k)) ' = ' char(au.expressoes(k))];
   definicoes{baseDef+2}=[au.descricao{k} ' [' au.unidade{k} ']'];
   definicoes{baseDef+3}='';
  end
  linhas=[linhas;definicoes];
  linhas{end+1}='Para derivar em q, aplique a regra da cadeia ou expanda somente o componente necessario com expandir_definicoes_simbolicas(out,expr).';
  if isfield(out,'representacao')
   linhas{end+1}='RRR 6 GL: avaliar_rrr6_parametrico resolve os blocos em ordem, sem expansao global. Auxiliares NAO sao constantes ao derivar em q.';
  end
 end
elseif strcmp(campo,'parametros')
 linhas={'PARAMETRO : SIGNIFICADO [UNIDADE]';''};
 for k=1:size(out.parametros,1),linhas{end+1}=sprintf('%s : %s [%s]',out.parametros{k,:});end %#ok<AGROW>
 expr=[];
elseif ~isfield(s,campo)
 linhas={['O campo ' campo ' nao se aplica a este modelo.']};expr=[];
else
 expr=s.(campo);tam=size(expr);
 if i>0,assert(i<=tam(1),'Linha fora da matriz.');expr=expr(i,:);end
 if j>0,assert(j<=tam(2),'Coluna fora da matriz.');expr=expr(:,j);end
 linhas={sprintf('%s - dimensao completa: %d x %d',campo,tam(1),tam(2)); ...
  sprintf('Linha: %d; coluna: %d (0 = todas)',i,j);''};
 if strcmp(campo,'Q')||strcmp(campo,'tau')
  if strcmp(out.fonte,'stewart')
   linhas{end+1}='J(q) transposto * f = Q_requerido. A expressao abaixo e Q, nao as seis forcas f expandidas.';
  else
   linhas{end+1}='Esforco de cada coordenada: N para P; N*m para R. A ordem e a de q.';
  end
  if strcmp(campo,'Q'),linhas{end+1}='BASE = M*ddq + H1 + H2 + G';
  else,linhas{end+1}='COMPLETA = M*ddq + H1 + H2 + D + G - Qext - Qdis';end
  linhas{end+1}='';
 end
 if strcmp(estilo,'latex')
  linhas{end+1}=latex(expr);
 elseif any(strcmp(campo,{'Q','tau'}))&&size(expr,2)==1
  indices=1:tam(1);if i>0,indices=i;end
  for k=1:numel(indices)
   idx=indices(k);
   if strcmp(out.fonte,'stewart')
    rotulo=sprintf('Q_%d',idx);
   elseif isfield(s,'esforcos'),rotulo=s.esforcos{idx};
   elseif out.tipo(idx)=='P',rotulo=sprintf('F_%d',idx);
   else
    rotulo=sprintf('tau_%d',idx);
   end
   linhas{end+1}=[rotulo ' = ' char(expr(k))]; %#ok<AGROW>
  end
 else
  rotulo=campo;if strcmp(campo,'inercia'),rotulo='M*ddq';end
  if numel(s.(campo))>1&&(i>0||j>0),rotulo=sprintf('%s (linha %d, coluna %d)',rotulo,i,j);end
  linhas{end+1}=[rotulo ' = ' char(expr)];
 end
end
if strcmp(estilo,'latex')&&~isempty(expr)
 lhs=campo;
 if strcmp(campo,'inercia'),lhs='M\ddot{q}';end
 if strcmp(campo,'Jv'),lhs='J_v';end
 if strcmp(campo,'Jw'),lhs='J_w';end
 if strcmp(campo,'Jphi'),lhs='J_{\phi}';end
 if strcmp(campo,'Rayleigh'),lhs='\mathcal{R}';end
 if any(strcmp(campo,{'Q','tau'}))&&isfield(s,'esforcos')
  ids=1:numel(s.esforcos);if i>0,ids=i;end
  le=sym(zeros(numel(ids),1));for k=1:numel(ids),le(k)=sym(s.esforcos{ids(k)});end
  lhs=latex(le);
 elseif any(strcmp(campo,{'Q','tau'}))
  lhs='Q_{requerido}';if ~strcmp(out.fonte,'stewart'),lhs='\tau';end
  if i>0,lhs=[ '{' lhs '}_{' num2str(i) '}' ];end
 elseif numel(s.(campo))>1&&(i>0||j>0)
  li=':';co=':';if i>0,li=num2str(i);end;if j>0,co=num2str(j);end
  lhs=['{' lhs '}_{' li ',' co '}'];
 end
 texto=sprintf('%% %s\n\\[\n%s = %s\n\\]\n',out.nome,lhs,latex(expr));
elseif strcmp(estilo,'latex')
 texto=sprintf('\\begin{verbatim}\n%s\n\\end{verbatim}\n',strjoin([cab;linhas(:)],newline));
else
 texto=strjoin([cab;linhas(:)],newline);
end
if (incluirDefinicoes||strcmp(estilo,'latex'))&&~strcmp(campo,'definicoes')&&isfield(out,'auxiliares')&&~isempty(out.auxiliares.simbolos)
 defs=texto_equacoes_dinamica(out,'definicoes',0,0,'texto',false);
 if strcmp(estilo,'latex'),defs=sprintf('\\begin{verbatim}\n%s\n\\end{verbatim}\n',defs);end
 texto=[texto sprintf('\n\n') defs];
end
end
