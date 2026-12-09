function validar_entradas_cinematicas(c)
% PAPEL DESTE ARQUIVO: Rejeita formatos, dimensoes e limites invalidos antes da FK/IK.
% SE O PROFESSOR PERGUNTAR: Validacao de entrada nao prova alcance: a solucao precisa passar
% pela direta, inversa e verificacao dos limites.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% VALIDAR_ENTRADAS_CINEMATICAS Rejeita dados invalidos antes da FK/IK.
if isfield(c,'caminho') && startsWith(char(c.caminho),'superficie_')
    sup=struct;if isfield(c,'superficie'),sup=c.superficie;end
    caminho_superficie(c.caminho,sup,0);caminho_superficie(c.caminho,sup,1);
end
vetores={'l','m','qInicial','qmin','qmax','e1','e2','e3','eTCP','piF','pfF','cF','eulerInicial','eulerFinal'};
for k=1:numel(vetores)
    nome=vetores{k};
    if isfield(c,nome),validateattributes(c.(nome),{'numeric'},{'real','finite','numel',3},mfilename,nome);end
end
if isfield(c,'l')
    if any(c.l(:)<0),error('robotica:GeometriaInvalida','Comprimentos nao podem ser negativos.');end
    if isfield(c,'tipo') && ismember(char(c.tipo),{'Antropomorfico RRR','SCARA RRP'}) && any(c.l(2:3)<=0)
        error('robotica:GeometriaInvalida','Os dois elos moveis de RRR/SCARA devem ser positivos.');
    end
end
if isfield(c,'m') && any(c.m(:)<=0),error('robotica:MassaInvalida','Massas devem ser positivas.');end
if isfield(c,'tempo'),validateattributes(c.tempo,{'numeric'},{'real','finite','scalar','positive'},mfilename,'tempo');end
if isfield(c,'intervalos'),validateattributes(c.intervalos,{'numeric'},{'real','finite','scalar','integer','>=',2,'<=',3200},mfilename,'intervalos');end
for nome={'limiarSingular','lambdaDLS'}
    if isfield(c,nome{1}),validateattributes(c.(nome{1}),{'numeric'},{'real','finite','scalar','positive'},mfilename,nome{1});end
end
for nome={'qPulso0','qPulsoMin','qPulsoMax'}
    if isfield(c,nome{1}),validateattributes(c.(nome{1}),{'numeric'},{'real','finite','vector','nonempty'},mfilename,nome{1});end
end
for nome={'lPulso','lEfetuador'}
    if isfield(c,nome{1}),validateattributes(c.(nome{1}),{'numeric'},{'real','finite','scalar','nonnegative'},mfilename,nome{1});end
end
if isfield(c,'qmin') && isfield(c,'qmax') && any(c.qmin(:)>c.qmax(:))
    error('robotica:LimitesInvalidos','Minimos articulares devem ser <= maximos.');
end
if isfield(c,'pontosF') && ~isempty(c.pontosF)
    validateattributes(c.pontosF,{'numeric'},{'real','finite','2d','nrows',3},mfilename,'pontosF');
end
if isfield(c,'plano')
    for nome={'origem','normal','x'}
        if ~isfield(c.plano,nome{1}),error('robotica:PlanoInvalido','Plano sem campo %s.',nome{1});end
        validateattributes(c.plano.(nome{1}),{'numeric'},{'real','finite','numel',3},mfilename,['plano.' nome{1}]);
    end
    n=c.plano.normal(:);x=c.plano.x(:);
    if norm(n)<1e-12 || norm(x)<1e-12 || norm(cross(n,x))<=1e-10*norm(n)*norm(x)
        error('robotica:PlanoInvalido','Normal e eixo x do plano devem ser nao nulos e nao paralelos.');
    end
end
if isfield(c,'mundo')
    for nome={'origemBase','eulerBaseZYX','min','max'}
        if isfield(c.mundo,nome{1}),validateattributes(c.mundo.(nome{1}),{'numeric'},{'real','finite','numel',3},mfilename,['mundo.' nome{1}]);end
    end
    if isfield(c.mundo,'min') && isfield(c.mundo,'max') && any(c.mundo.min(:)>=c.mundo.max(:))
        error('robotica:CelulaInvalida','Minimos da celula devem ser menores que maximos.');
    end
end
end
