function fig = abrir_stewart_dinamica()
% Reutiliza uma janela existente, evitando varias copias sobrepostas.
f=findall(0,'Type','figure','Tag','app_stewart');
if isempty(f),fig=app_stewart_dinamica();else,fig=f(1);set(fig,'Visible','on');figure(fig);end
end
