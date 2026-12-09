function enquadrar_comparacao(ax,desejada,realizada)
% PAPEL DESTE ARQUIVO: Escolhe limites de camera para comparar trajetorias.
% SE O PROFESSOR PERGUNTAR: O enquadramento nao desloca os pontos nem altera os erros
% calculados.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% ENQUADRAR_COMPARACAO Escala metrica comum, inclusive em retas e pontos.
% Limites cubicos evitam um eixo quase nulo esmagar a vista 3D.
P=[desejada realizada];P=P(:,all(isfinite(P),1));
if isempty(P),P=zeros(3,1);end
lo=min(P,[],2);hi=max(P,[],2);centro=(lo+hi)/2;
amplitude=max(.15,max(hi-lo));
ax.CameraPositionMode='auto';ax.CameraTargetMode='auto';
ax.CameraUpVectorMode='auto';ax.CameraViewAngleMode='auto';
ax.PlotBoxAspectRatioMode='auto';
axis(ax,'equal');
xlim(ax,centro(1)+[-.7 .7]*amplitude);
ylim(ax,centro(2)+[-.7 .7]*amplitude);
zlim(ax,centro(3)+[-.7 .7]*amplitude);
view(ax,[-38 22]);ax.Projection='orthographic';
end
