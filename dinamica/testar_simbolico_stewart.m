function testar_simbolico_stewart()
out=calcular_simbolico_dinamica(struct('fonte','stewart'),@(mensagem)fprintf('%s\n',mensagem));s=out.s;
fprintf('Modelo Stewart gerado; preparando avaliacao independente...\n');
p=parametros_stewart();p.k=(1:6)';p.l0=.6*ones(6,1);p.b=(1:6)'*.1;
p.inercia=[.3 .01 -.02;.01 .35 .01;-.02 .01 .5];
q=[.02;-.03;.85;.12;-.15;.2];v=[.1;.02;-.03;.12;-.1;.2];a=[.2;-.1;.03;-.12;.2;.1];
F=[2;-3;1];mom=[.1;.2;-.3];pe=[.02;-.03;.04];Qd=-(1:6)'*.02;
c=struct('forca',F,'momento',mom,'ponto',pe);d=dinamica_stewart(p,q,v,a,c,Qd);
vars=[s.q;s.dq;s.ddq];val=[q;v;a];
for k=1:size(out.parametros,1)
 nome=out.parametros{k,1};x=NaN;
 if strcmp(nome,'m'),x=p.massa;end
 tok=regexp(nome,'^([AB])(\d+)_(\d+)$','tokens','once');
 if ~isempty(tok)
  if strcmp(tok{1},'A'),ar=p.plataforma;else,ar=p.base;end
  x=ar(str2double(tok{3}),str2double(tok{2}));
 end
 tok=regexp(nome,'^Icm_(xx|yy|zz|xy|xz|yz)$','tokens','once');
 if ~isempty(tok)
  pares={'xx','yy','zz','xy','xz','yz'};lin=[1 2 3 1 1 2];col=[1 2 3 2 3 3];i=find(strcmp(tok{1},pares));x=p.inercia(lin(i),col(i));
 end
 prefixos={'c_','g_','pe_','k_','l0_','b_','Qdis_','Fext_','Mext_'};
 vetores={p.cm,p.gravidade,pe,p.k,p.l0,p.b,Qd,F,mom};
 for i=1:numel(prefixos)
  if strncmp(nome,prefixos{i},numel(prefixos{i})),idx=str2double(nome(numel(prefixos{i})+1:end));x=vetores{i}(idx);end
 end
 assert(isfinite(x),['Parametro de teste ausente: ' nome]);
 vars=[vars;sym(nome,'real')];val=[val;x]; %#ok<AGROW>
end
aux=out.auxiliares;quantidadeBase=numel(vars);
vars=[vars;aux.simbolos];val=[val;zeros(numel(aux.simbolos),1)];
for grupo=1:numel(aux.grupos)
 ids=aux.grupos{grupo};if isempty(ids),continue;end
 fav=matlabFunction(aux.expressoes(ids(:)),'Vars',vars.');entradas=num2cell(val);calculados=fav(entradas{:});
 val(quantidadeBase+ids(:))=calculados(:);
end
expr=[s.M(:);s.C(:);s.h;s.G;s.D;s.Qext;s.Qdis;s.tau;s.K;s.P;s.J(:)];
ref=[d.M(:);d.C(:);d.h;d.G;d.D;d.Qext;d.Qdis;d.J.'*d.forcas;d.K;d.P;d.J(:)];
fprintf('Convertendo expressoes em avaliador numerico...\n');
favaliar=matlabFunction(expr,'Vars',vars.');
fprintf('Avaliando expressoes...\n');entradas=num2cell(val);numeros=favaliar(entradas{:});
assert(norm(numeros-ref,inf)<1e-8*max(1,norm(ref,inf)));
fprintf('Stewart parametrica: M, h, G, J, molas, cargas e sistema J transposto*f: OK\nSIMBOLICO_STEWART_APROVADO\n');
end
