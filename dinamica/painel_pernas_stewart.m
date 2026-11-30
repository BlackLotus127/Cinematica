function painel=painel_pernas_stewart(parent,inicial,comprimentos,aoEditar)
% Editor compartilhado: nenhum valor didatico e aplicado sem acao explicita.
if nargin<4,aoEditar=@(~,~)[];end
raiz=uigridlayout(parent,[3 1]);raiz.RowHeight={64,34,'1x'};
uilabel(raiz,'Text',{'Duas partes por perna: cilindro ligado a base e haste ligada ao topo. CM e tensor no CM, nos eixos do corpo; z aponta base -> topo.';...
 'U=Rref*Rx(alpha)*Ry(beta); haste sem giro relativo ao cilindro. Montagens Rref nos eixos da base {0}. Sem folgas/flexibilidade.'},'WordWrap','on');
barra=uigridlayout(raiz,[1 2]);barra.Padding=[0 0 0 0];
ativo=uicheckbox(barra,'Text','Incluir massa/inercia das pernas','Tag','UsarInerciaPernasStewart','ValueChangedFcn',@editar);
exemplo=uibutton(barra,'Text','Preencher exemplo DIDATICO','Tag','ExemploPernasStewart','ButtonPushedFcn',@demonstrar);
abas=uitabgroup(raiz);corpos=uitab(abas,'Title','Cilindros e hastes');g=uigridlayout(corpos,[1 1]);
nomes=cell(12,1);for indiceNome=1:6,nomes{indiceNome}=sprintf('Cilindro %d',indiceNome);nomes{indiceNome+6}=sprintf('Haste %d',indiceNome);end
fisica=uitable(g,'Data',zeros(12,10),'ColumnName',{'m [kg]','CMx [m]','CMy','CMz','Ixx','Iyy','Izz','Ixy','Ixz','Iyz'},...
 'RowName',nomes,'ColumnEditable',true(1,10),'CellEditCallback',@editar,'Tag','CorposPernasStewart');
montagem=uitab(abas,'Title','Montagem das juntas U');g=uigridlayout(montagem,[2 1]);g.RowHeight={60,'1x'};
uilabel(g,'Text','Euler ZYX [roll pitch yaw] em radianos da referencia fixa de cada universal, nos eixos da base {0}. Nao sao os angulos variaveis da perna. Singularidades de montagem sao rejeitadas.','WordWrap','on');
referencias=uitable(g,'Data',zeros(6,3),'ColumnName',{'roll [rad]','pitch [rad]','yaw [rad]'},'ColumnEditable',true(1,3),'CellEditCallback',@editar,'Tag','MontagemUPernasStewart');
transmissao=uitab(abas,'Title','Transmissao');g=uigridlayout(transmissao,[3 1]);g.RowHeight={72,'1x',60};
uilabel(g,'Text','Massa equivalente refletida mu [kg] acrescenta K=mu*dl^2/2. Fuso ideal: mu=Jmotor*(2*pi/avanco)^2 (avanco em m/volta). Nao e peso adicional: massa/tensor do corpo entram na outra tabela.','WordWrap','on');
refletida=uitable(g,'Data',zeros(6,1),'ColumnName',{'mu refletida [kg]'},'ColumnEditable',true,'CellEditCallback',@editar,'Tag','MassaRefletidaStewart');
nota=uilabel(g,'Text','','WordWrap','on');habilitado=true;aplicar(inicial);
painel=struct('ler',@ler,'aplicar',@aplicar,'habilitar',@habilitar);
    function editar(~,~)
        nota.Text='Dados editados: propriedades fornecidas pelo usuario. Recalcule os esforcos.';atualizar();aoEditar([],[]);
    end
    function demonstrar(~,~)
        aplicar(exemplo_pernas_stewart(comprimentos));aoEditar([],[]);
    end
    function p=ler()
        p=parametros_pernas_stewart();
        if ~ativo.Value,return,end
        p.ativo=true;a=fisica.Data;assert(isnumeric(a)&&isequal(size(a),[12 10]),'Tabela das pernas deve ter 12 x 10 numeros.');
        for j=1:2
            for i=1:6
                v=a(i+(j-1)*6,:);p.massas(i,j)=v(1);p.cm(:,i,j)=v(2:4).';
                p.inercias(:,:,i,j)=[v(5) v(8) v(9);v(8) v(6) v(10);v(9) v(10) v(7)];
            end
        end
        a=referencias.Data;assert(isnumeric(a)&&isequal(size(a),[6 3])&&isreal(a)&&all(isfinite(a(:))),'Montagens U devem ser 6 x 3 reais finitas.');
        for i=1:6,p.referenciasU(:,:,i)=rotacao(a(i,:));end
        p.massaRefletida=refletida.Data;p.descricao=nota.Text;validar_pernas_stewart(p);
    end
    function aplicar(p)
        validar_pernas_stewart(p);a=zeros(12,10);angulos=zeros(6,3);
        for j=1:2
            for i=1:6
                I=p.inercias(:,:,i,j);a(i+(j-1)*6,:)=[p.massas(i,j) p.cm(:,i,j).' I(1,1) I(2,2) I(3,3) I(1,2) I(1,3) I(2,3)];
            end
        end
        for i=1:6
            R=p.referenciasU(:,:,i);b=atan2(-R(3,1),hypot(R(1,1),R(2,1)));
            if hypot(R(1,1),R(2,1))>1e-10,a1=atan2(R(3,2),R(3,3));c=atan2(R(2,1),R(1,1));
            else,a1=atan2(-R(2,3),R(2,2));c=0;end
            angulos(i,:)=[a1 b c];
        end
        fisica.Data=a;referencias.Data=angulos;refletida.Data=p.massaRefletida;ativo.Value=p.ativo;
        if isfield(p,'descricao'),nota.Text=p.descricao;else,nota.Text='Propriedades fornecidas pelo usuario.';end
        atualizar();
    end
    function habilitar(valor)
        habilitado=valor;atualizar();
    end
    function atualizar()
        estado='off';if habilitado,estado='on';end
        ativo.Enable=estado;exemplo.Enable=estado;
        editarDados=habilitado&&ativo.Value;
        fisica.ColumnEditable=repmat(editarDados,1,10);referencias.ColumnEditable=repmat(editarDados,1,3);refletida.ColumnEditable=editarDados;
    end
end
function R=rotacao(v)
a=v(1);b=v(2);c=v(3);R=[cos(c) -sin(c) 0;sin(c) cos(c) 0;0 0 1]*...
 [cos(b) 0 sin(b);0 1 0;-sin(b) 0 cos(b)]*[1 0 0;0 cos(a) -sin(a);0 sin(a) cos(a)];
end
