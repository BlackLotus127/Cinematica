function relatorio = auditar_programa(incluir_simbolico,incluir_interface)
% AUDITAR_PROGRAMA Executa baterias existentes e guarda resumo em estrutura.
% auditar_programa(false,false): numerico, sem toolboxes nem janelas.
% auditar_programa(true,true): inclui simbolico e testes das interfaces.
% Feche o app antes de testar interfaces. Pode levar varios minutos.
% Inclui RRR 6 GL parametrico fatorado quando incluir_simbolico=true.
if nargin<1,incluir_simbolico=true;end
if nargin<2,incluir_interface=false;end
assert(islogical(incluir_simbolico)&&isscalar(incluir_simbolico),'Use true/false.');
assert(islogical(incluir_interface)&&isscalar(incluir_interface),'Use true/false.');
rngAnterior=rng;limpeza=onCleanup(@()rng(rngAnterior));
testes={@conferir_rrr,@testar_manipuladores,@testar_seis_gdl,@testar_cilindricos, ...
 @testar_stewart,@testar_pernas_stewart,@testar_condicoes_professor,@testar_capitulo2, ...
 @testar_notas_dinamica,@testar_revisao_livros};
nomes=cellfun(@func2str,testes,'UniformOutput',false);
testes{end+1}=@()testar_painel_dinamica(incluir_simbolico);nomes{end+1}='testar_painel_dinamica';
if incluir_simbolico
 extra={@testar_rotina,@testar_etapas_professor,@testar_notas_dinamica_simbolica, ...
 @testar_simbolico_seis_gdl,@testar_rrr6_parametrico,@testar_simbolico_stewart};
 rotulos={'testar_rotina','testar_etapas_professor','testar_notas_dinamica_simbolica', ...
 'testar_simbolico_seis_gdl','testar_rrr6_parametrico','testar_simbolico_stewart'};
 testes=[testes extra];nomes=[nomes rotulos];
end
if incluir_interface
 extra={@()testar_interface_dinamica(incluir_simbolico),@testar_interface_seis_gdl, ...
 @testar_interface_stewart,@testar_interface_pernas_stewart,@testar_layout_dinamica};
 rotulos={'testar_interface_dinamica','testar_interface_seis_gdl','testar_interface_stewart','testar_interface_pernas_stewart','testar_layout_dinamica'};
 testes=[testes extra];nomes=[nomes rotulos];
 if incluir_simbolico,testes{end+1}=@testar_interface_simbolica;nomes{end+1}='testar_interface_simbolica';end
end
relatorio=struct('data',char(datetime('now','Format','yyyy-MM-dd HH:mm:ss')),'simbolico',incluir_simbolico, ...
 'interface',incluir_interface,'excluido','Expansao global do RRR 6 GL: usa representacao fatorada exata.', ...
 'testes',struct('nome',{},'aprovado',{},'segundos',{},'erro',{}),'aprovado',false);
for k=1:numel(testes)
 fprintf('\n[%d/%d] %s\n',k,numel(testes),nomes{k});inicio=tic;ok=true;mensagem='';
 try
  feval(testes{k});
 catch err
  ok=false;mensagem=err.message;fprintf(2,'FALHOU: %s\n',mensagem);
 end
 relatorio.testes(k)=struct('nome',nomes{k},'aprovado',ok,'segundos',toc(inicio),'erro',mensagem);
end
relatorio.aprovado=all([relatorio.testes.aprovado]);
fprintf('\nResumo: %d/%d baterias aprovadas.\n',sum([relatorio.testes.aprovado]),numel(testes));
fprintf('Simbolico incluido: %d. Interface incluida: %d.\n',incluir_simbolico,incluir_interface);
fprintf('%s\n',relatorio.excluido);
if relatorio.aprovado
 fprintf('AUDITORIA_APROVADA_NO_ESCOPO_EXECUTADO\n');
else
 fprintf(2,'AUDITORIA_COM_FALHAS: consulte relatorio.testes.\n');
end
end
