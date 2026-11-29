function testar_interface_pernas_stewart()
% Editor compartilhado: exemplo explicito, edicao, recarga e modo ideal.
f=uifigure('Visible','off','Name','Teste pernas Stewart');limpar=onCleanup(@()deleteSeAtiva(f)); %#ok<NASGU>
painel=painel_pernas_stewart(f,parametros_pernas_stewart(),.7*ones(6,1));
p=painel.ler();assert(~p.ativo&&all(p.massas(:)==0),'Editor inventou massas.');
b=findall(f,'Tag','ExemploPernasStewart');cb=b.ButtonPushedFcn;cb(b,[]);
p=painel.ler();assert(p.ativo&&all(p.massas(:)>0)&&all(p.massaRefletida>0),'Exemplo nao preencheu dados.');
painel.aplicar(p);rec=painel.ler();assert(norm(rec.inercias(:)-p.inercias(:),inf)<1e-12,'Recarga mudou tensores.');
painel.habilitar(false);a=findall(f,'Tag','CorposPernasStewart');assert(~any(a.ColumnEditable),'Edicao nao foi bloqueada.');painel.habilitar(true);
a.Data(1,1)=NaN;falhou=false;try,painel.ler();catch,falhou=true;end;assert(falhou,'NaN foi aceito.');
ativa=findall(f,'Tag','UsarInerciaPernasStewart');ativa.Value=false;
p=painel.ler();assert(~p.ativo&&all(p.massas(:)==0),'Modo ideal manteve massas.');
fprintf('INTERFACE_PERNAS_STEWART_APROVADA_NO_ESCOPO_EXECUTADO\n');
end
function deleteSeAtiva(f),if isgraphics(f),delete(f);end,end
