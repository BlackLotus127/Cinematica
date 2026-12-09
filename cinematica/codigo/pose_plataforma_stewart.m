function [Xplat,Tbp,Tbtcp]=pose_plataforma_stewart(Xtcp,e)
% PAPEL DESTE ARQUIVO: Converte a pose do TCP na pose do centro da plataforma.
% SE O PROFESSOR PERGUNTAR: Cap. 2: p_plataforma=p_TCP-R*e; ambas compartilham R neste modelo de
% montagem fixa.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% Uma unica amostra: recua o TCP com sua propria orientacao, em {0}.
% Usada pelo aplicativo e pelos testes; evita indexacao linear de historicos.
validateattributes(Xtcp,{'numeric'},{'real','finite','vector','numel',6});
validateattributes(e,{'numeric'},{'real','finite','vector','numel',3});
Xtcp=Xtcp(:);e=e(:);
R=funcoes_stewart('rotacao',Xtcp(4),Xtcp(5),Xtcp(6));
Xplat=Xtcp;Xplat(1:3)=Xtcp(1:3)-R*e;
Tbp=[R Xplat(1:3);0 0 0 1];Tbtcp=[R Xtcp(1:3);0 0 0 1];
end
