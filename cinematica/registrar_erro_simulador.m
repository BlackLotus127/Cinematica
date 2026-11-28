function caminho=registrar_erro_simulador(erro,contexto)
% REGISTRAR_ERRO_SIMULADOR Preserva erros mesmo se a interface nao abrir.
if nargin<2,contexto='Simulador de robotica';end
caminho=fullfile(fileparts(mfilename('fullpath')),'robotica_ultimo_erro.txt');
relatorio=getReport(erro,'extended','hyperlinks','off');
texto=sprintf('%s\nMATLAB: %s\nPasta: %s\nApp: %s\nLayout: %s\n\n%s\n',...
    char(contexto),version,pwd,which('app_cadeias_abertas_com_pulso'),which('area_rolavel_responsiva'),relatorio);
fprintf(2,'\n%s\n',texto);
try
    fid=fopen(caminho,'w','n','UTF-8');
    if fid<0
        caminho=fullfile(tempdir,'robotica_ultimo_erro.txt');
        fid=fopen(caminho,'w','n','UTF-8');
    end
    if fid<0,caminho='';return,end
    limpar=onCleanup(@()fclose(fid));
    fprintf(fid,'%s',texto);
    fprintf(2,'Relatorio salvo em: %s\n',caminho);
catch
    % Uma falha de gravacao nunca deve substituir a excecao original.
    caminho='';
end
end
