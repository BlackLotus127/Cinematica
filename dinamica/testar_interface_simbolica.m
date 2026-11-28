function testar_interface_simbolica()
% Mesmo painel numerico; a janela simbolica nao consome seus valores.
f=app_dinamica([],'off');limpeza=onCleanup(@()fechar()); %#ok<NASGU>
s=guidata(f);h=s.handles;
set(h.modo,'Value',2);cb=get(h.modo,'Callback');cb(h.modo,[]);
cb=get(h.calcular,'Callback');cb(h.calcular,[]);s=guidata(f);antes=s.resultado.dinamica.tau;
cb=get(h.simbolico,'Callback');cb(h.simbolico,[]);
s=guidata(f);assert(~s.ocupado&&strcmp(get(h.calcular,'Enable'),'on')&&strcmp(get(h.simbolico,'Enable'),'on'));
assert(~isempty(strfind(get(h.calcular,'String'),'num')));
assert(~isempty(strfind(get(h.simbolico,'String'),'simb')));
ajuda=app_ajuda_dinamica('off');assert(ishandle(ajuda));
d=dicionario_termos_dinamica();assert(any(strcmp(d(:,1),'M*ddq'))&&any(strcmp(d(:,1),'J / Jv / Jw')));
cfg=configuracao_dinamica('livro',1);cfg.parametros.m=999;cfg.parametros.k=888;cfg.q=777;
f2=app_equacoes_dinamica(cfg,'off');t=guidata(f2);assert(isempty(t.ultimo_erro));
assert(strcmp(get(t.handles.linha,'Enable'),'on')&&strcmp(get(t.handles.coluna,'Enable'),'on'));
texto=texto_equacoes_dinamica(t.resultado,'Q');
assert(~isempty(strfind(texto,'F ='))&&~isempty(strfind(texto,'m'))&&~isempty(strfind(texto,'k')));
assert(isempty(strfind(texto,'999'))&&isempty(strfind(texto,'888'))&&isempty(strfind(texto,'777')));
% Cada selecao apresenta os termos sem substituir parametros.
opcoes=get(t.handles.secao,'String');
for k=1:numel(opcoes)
 set(t.handles.secao,'Value',k);cb=get(t.handles.secao,'Callback');cb(t.handles.secao,[]);
 assert(~isempty(get(t.handles.texto,'String')));
end
arquivo=[tempname '.txt'];fid=fopen(arquivo,'w');fprintf(fid,'%s',texto);fclose(fid);r=fileread(arquivo);delete(arquivo);assert(strcmp(r,texto));
tex=texto_equacoes_dinamica(t.resultado,'Q',0,0,'latex');assert(~isempty(strfind(tex,'\[')));
% Definicoes encadeadas acompanham a exportacao e podem ser resolvidas.
toy=t.resultado;ar=sym('aux_r','real');al=sym('aux_l','real');L=sym('L','real');k=sym('k','real');x=sym('x','real');
toy.auxiliares=struct('simbolos',[ar;al],'expressoes',[x+L;ar+L], ...
 'descricao',{{'Deslocamento auxiliar','Deslocamento composto'}},'unidade',{{'m','m'}},'grupos',{{1,2}});
toy.s.Q=k*al;
verifica_zero(expandir_definicoes_simbolicas(toy,toy.s.Q)-k*(x+2*L));
comDefs=texto_equacoes_dinamica(toy,'Q',0,0,'texto',true);
assert(~isempty(strfind(comDefs,'aux_r ='))&&~isempty(strfind(comDefs,'aux_l =')));
comDefs=texto_equacoes_dinamica(toy,'Q',0,0,'latex',true);
assert(~isempty(strfind(comDefs,'begin{verbatim}')));

depois=guidata(f);assert(isequal(antes,depois.resultado.dinamica.tau));
assert(strcmp(get(h.exportar,'Enable'),'on'));
fprintf('Simbolico: parametros livres, equacao F, consulta, TXT/LaTeX e resultado numerico preservado: OK\nINTERFACE_SIMBOLICA_APROVADA\n');
end
function fechar()
for tag={'app_dinamica','equacoes_simbolicas_dinamica','ajuda_termos_dinamica'}
 f=findall(0,'Type','figure','Tag',tag{1});for k=1:numel(f),close(f(k));end
end
end
