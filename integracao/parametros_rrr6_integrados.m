function valores=parametros_rrr6_integrados(out,origem)
% Substituicao explicita opcional do snapshot; nao muda as equacoes livres.
assert(strcmp(out.modoRRR,'integrado'),'Use o modelo simbolico integrado.');
c=origem.cfg;f=origem.fisica;valores=nan(size(out.parametros,1),1);
elos=[];if isfield(f,'cargasAdicionais'),elos=[f.cargasAdicionais.elo];end
assert(isequal(elos,out.elosCargas),'Topologia das cargas mudou: reconstrua o simbolico.');
for k=1:numel(valores)
 nome=out.parametros{k,1};valor=NaN;
 switch nome
  case 'h',valor=c.l(1);
  case 'L1',valor=c.l(2);
  case 'L2',valor=c.l(3);
  case 'lp',valor=c.lPulso;
  case 'le',valor=c.lEfetuador;
  otherwise
   t=regexp(nome,'^m_(\d+)$','tokens','once');if ~isempty(t),valor=f.massas(str2double(t{1}));end
   t=regexp(nome,'^c(\d+)_(\d+)$','tokens','once');if ~isempty(t),valor=f.cm(str2double(t{2}),str2double(t{1}));end
   t=regexp(nome,'^I(\d+)_(xx|yy|zz|xy|xz|yz)$','tokens','once');
   if ~isempty(t)
    idx=find(strcmp(t{2},{'xx','yy','zz','xy','xz','yz'}));lin=[1 2 3 1 1 2];col=[1 2 3 2 3 3];
    valor=f.inercias(lin(idx),col(idx),str2double(t{1}));
   end
   t=regexp(nome,'^B(\d+)_(\d+)$','tokens','once');if ~isempty(t),valor=f.B(str2double(t{1}),str2double(t{2}));end
   prefixos={'g_','Qdis_','Fext_','Mext_','beta_','O_','et_'};
   vetores={f.gravidade,f.Qdis,f.forcaW,f.momentoW,c.mundo.eulerBaseZYX,c.mundo.origemBase,c.eTCP};
   for z=1:numel(prefixos)
    if strncmp(nome,prefixos{z},numel(prefixos{z})),v=vetores{z};valor=v(str2double(nome(numel(prefixos{z})+1:end)));end
   end
   t=regexp(nome,'^e([123])_(\d+)$','tokens','once');
   if ~isempty(t)
    v=zeros(3,1);campo=['e' t{1}];if isfield(c,campo),v=c.(campo);end
    valor=v(str2double(t{2}));
   end
   t=regexp(nome,'^(pc|Fc|Mc)(\d+)_(\d+)$','tokens','once');
   if ~isempty(t)
    carga=f.cargasAdicionais(str2double(t{2}));
    switch t{1},case 'pc',v=carga.ponto;case 'Fc',v=carga.forca;otherwise,v=carga.momento;end
    valor=v(str2double(t{3}));
   end
 end
 assert(isnumeric(valor)&&isscalar(valor)&&isreal(valor)&&isfinite(valor),['Parametro fisico ausente/invalido: ' nome]);
 valores(k)=valor;
end
end
