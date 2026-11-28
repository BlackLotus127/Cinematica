function testar_interface_stewart()
f=app_stewart([],'off');limpeza=onCleanup(@()close(f)); %#ok<NASGU>
s=guidata(f);assert(isempty(s.ultimo_erro)&&~isempty(s.resultado));H=s.handles;
f0=s.resultado.forcas;
% Os mesmos seis esforcos recuperam aceleracao nula no modo direto.
v=get(H.estado,'Data');v(:,4)=f0;set(H.estado,'Data',v);chamar(H.estado,'CellEditCallback');
s=guidata(f);assert(isempty(s.resultado)&&strcmp(get(H.exportar,'Enable'),'off'));
set(H.modo,'Value',2);chamar(H.modo,'Callback');chamar(H.calcular,'Callback');
s=guidata(f);assert(isempty(s.ultimo_erro)&&norm(s.resultado.ddq,inf)<1e-10);
% Forca externa, mola, atrito e Qdis pela interface.
v=get(H.estado,'Data');v(:,2)=.1;v(:,3)=.2;set(H.estado,'Data',v);set(H.modo,'Value',1);
v=get(H.atuadores,'Data');v(:,1)=2;v(:,2)=3;v(:,3)=.7;v(:,4)=-1;set(H.atuadores,'Data',v);
v=get(H.carga,'Data');v(1,:)=[1 2 -3];set(H.carga,'Data',v);chamar(H.calcular,'Callback');
s=guidata(f);assert(isempty(s.ultimo_erro)&&norm(s.resultado.erro,inf)<1e-10);
assert(norm(sum(get(H.termos,'Data'),2)-s.resultado.forcas,inf)<1e-10);
% Edicao de geometria e tensor invalido rejeitada sem resultado antigo.
v=get(H.corpo,'Data');v(5)=-1;set(H.corpo,'Data',v);chamar(H.calcular,'Callback');
s=guidata(f);assert(~isempty(s.ultimo_erro)&&isempty(s.resultado)&&strcmp(get(H.exportar,'Enable'),'off'));
v(5)=.3;set(H.corpo,'Data',v);chamar(H.calcular,'Callback');s=guidata(f);assert(isempty(s.ultimo_erro));
% Abas e persistencia numerica reutilizavel.
for k=1:5
 chamar(H.abas(k),'Callback');chamar(H.abasR(k),'Callback');
 assert(strcmp(get(H.paineis(k),'Visible'),'on')&&strcmp(get(H.paineisR(k),'Visible'),'on'));
end
configuracao=s.configuracao;resultado=s.resultado;arquivo=[tempname '.mat']; %#ok<NASGU>
save(arquivo,'configuracao','resultado','-v7');r=load(arquivo);delete(arquivo);
f2=app_stewart(r.configuracao,'off');s2=guidata(f2);close(f2);
assert(norm(s2.resultado.forcas-r.resultado.forcas,inf)<1e-10);
fprintf('Interface Stewart: inversa/direta, edicao, invalidacao, abas e MAT: OK\nSTEWART_INTERFACE_APROVADA\n');
end
function chamar(h,prop)
cb=get(h,prop);cb(h,[]);
end
