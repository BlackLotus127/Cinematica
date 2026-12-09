function resumo=resumo_validacao(out)
% PAPEL DESTE ARQUIVO: Resume rejeicoes e alertas da trajetoria inteira.
% SE O PROFESSOR PERGUNTAR: Distingue amostra invalida, fora da celula e singularidade; aprovado
% nas amostras nao significa ausencia de colisao.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% RESUMO_VALIDACAO Avisos persistentes da tarefa inteira, nao so do quadro.
problemas={};alertas={};
if isfield(out,'indices_invalidos') && ~isempty(out.indices_invalidos)
    k=out.indices_invalidos(1);causa='amostra invalida';
    if isfield(out,'status'),causa=char(out.status(k));end
    problemas{end+1}=sprintf('%d amostras invalidas; primeira t=%.3f s: %s',numel(out.indices_invalidos),out.t(k),causa);
end
numeroFora=0;
for campo={'indices_fora_sala','indices_fora_celula'}
    if isfield(out,campo{1}) && ~isempty(out.(campo{1})),numeroFora=numel(out.(campo{1}));break,end
end
if numeroFora>0,problemas{end+1}=sprintf('%d amostras fora da celula W',numeroFora);end
if isfield(out,'retemporizacao') && ~out.retemporizacao.limitesAtendidos
    problemas{end+1}='limites de velocidade/aceleracao informados excedidos';
end
if isfield(out,'indices_singulares') && ~isempty(out.indices_singulares)
    alertas{end+1}=sprintf('%d amostras proximas de singularidade',numel(out.indices_singulares));
    if isfield(out,'metodo_derivadas'),alertas{end+1}='dq/ddq sao estimativas diferenciais amortecidas nessa regiao';end
end
if isfield(out,'indices_cruzamento_eixo') && ~isempty(out.indices_cruzamento_eixo)
    alertas{end+1}='reta cruza o eixo da base entre amostras';
end
if isfield(out,'indices_mal_condicionados') && ~isempty(out.indices_mal_condicionados)
    alertas{end+1}='condicionamento normalizado desfavoravel';
end
% Gimbal lock de Euler e uma singularidade de representacao, nao prova fisica.
euler=[];
if isfield(out,'euler_ZYX'),euler=[euler;out.euler_ZYX(2,:)];end
if isfield(out,'euler_desejado_ZYX'),euler=[euler;out.euler_desejado_ZYX(2,:)];end
if isfield(out,'Xtcp_W'),euler=[euler;out.Xtcp_W(5,:)];end
if ~isempty(euler) && any(any(abs(cos(euler))<1e-6))
    alertas{end+1}='Euler ZYX perto de gimbal lock (representacao; nao confundir com Jacobiano fisico)';
end
if ~isempty(problemas)
    nivel='reprovada';texto=['REPROVADA: ' strjoin([problemas alertas],'; ') '.'];
elseif ~isempty(alertas)
    nivel='alerta';texto=['APROVADA COM ALERTA: ' strjoin(alertas,'; ') '.'];
else
    nivel='aprovada';texto='APROVADA nas amostras calculadas; sem certificacao de colisao.';
end
resumo=struct('nivel',nivel,'texto',texto,'bloqueiaAnimacao',~isempty(problemas));
end
