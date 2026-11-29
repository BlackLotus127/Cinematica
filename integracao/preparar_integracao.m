function pacote=preparar_integracao(out)
% Snapshot imutavel do resultado efetivo, nao dos campos possivelmente editados.
% Nenhuma massa de pulso, tensor, gravidade ou CM ausente e inventado aqui.
assert(isstruct(out)&&isfield(out,'t')&&numel(out.t)>1,'Simule antes de enviar para dinamica.');
t=out.t(:).';assert(all(isfinite(t))&&all(diff(t)>0),'Tempo invalido.');
for nome={'indices_invalidos','indices_fora_sala','indices_fora_celula'}
 if isfield(out,nome{1}),assert(isempty(out.(nome{1})),'Resultado reprovado; corrija a tarefa antes da dinamica.');end
end
if isfield(out,'validacao'),assert(~out.validacao.bloqueiaAnimacao,'Resultado reprovado para dinamica.');end
if isfield(out,'metodo_derivadas') && isfield(out,'indices_singulares') && ~isempty(out.indices_singulares)
 error('integracao:DerivadasAmortecidas',...
  'Trajetoria singular com derivadas diferenciais amortecidas. Valide/replaneje os estados antes de calcular esforcos fisicos.');
end

if isfield(out,'cfg')
 familia='serial';n=size(out.q,1);m=nan(n,1);
 if isfield(out.cfg,'m'),m(1:3)=out.cfg.m(:);end
 fisica=struct('massas',m,'cm',nan(3,n),'inercias',nan(3,3,n));
 if isfield(out,'P_cm_W') && isfield(out,'T01') && isfield(out,'T12') && isfield(out,'T23')
  campos={'T01','T12','T23'};locais=zeros(3,3,numel(t));
  for k=1:numel(t)
   T=out.TW0;
   for b=1:3
    T=T*out.(campos{b})(:,:,k);
    locais(:,b,k)=T(1:3,1:3).'*(out.P_cm_W(:,b,k)-T(1:3,4));
   end
  end
  for b=1:3
   diferencas=bsxfun(@minus,locais(:,b,:),locais(:,b,1));
   if all(isfinite(diferencas(:))) && max(abs(diferencas(:)))<1e-8
    fisica.cm(:,b)=locais(:,b,1);
   end
  end
 end
 estados=[out.q(:);out.dq(:);out.ddq(:)];
 assert(isequal(size(out.q),[n numel(t)])&&isequal(size(out.dq),size(out.q))&&isequal(size(out.ddq),size(out.q)),'Estado serial incompativel.');
else
 assert(isfield(out,'d')&&isfield(out,'Xplat')&&isfield(out,'twist')&&isfield(out,'ddTwist')&&isfield(out,'Tbp')&&isfield(out,'Tbtcp')&&isfield(out,'Q'),'Resultado Stewart incompleto.');
 for nome={'Xplat','Q','twist','ddTwist'}
  assert(isequal(size(out.(nome{1})),[6 numel(t)]),'Dimensoes inconsistentes no resultado Stewart.');
 end
 assert(isequal(size(out.Tbp),[4 4 numel(t)])&&isequal(size(out.Tbtcp),[4 4 numel(t)]),'Transformacoes Stewart incompletas.');
 familia='stewart';n=6;
 fisica=struct('massas',out.d.mPlataforma,'cm',zeros(3,1),'inercias',nan(3,3));
 estados=[out.Xplat(:);out.twist(:);out.ddTwist(:)];
end
assert(isreal(estados)&&all(isfinite(estados)),'Estados devem ser reais finitos.');
fisica.gravidade=[0;0;-9.81];fisica.B=zeros(n);fisica.forcaW=zeros(3,1);
fisica.pernas=parametros_pernas_stewart();
fisica.momentoW=zeros(3,1);fisica.Qdis=zeros(n,1);
fisica.cargasAdicionais=struct([]);fisica.molasK=zeros(6,1);fisica.molasRepouso=zeros(6,1);
pacote=struct('versao',1,'familia',familia,'origem',out,'fisica',fisica,...
 'unidades','SI: metros, radianos, segundos, kg, N, N.m; gravidade/cargas em W',...
 'nota','CM ausente ou variavel no frame local exige modelagem fisica; tensores ausentes nao sao inferidos. Pernas Stewart: modelo ideal inicial, inercia opcional mediante propriedades explicitas.');
end
