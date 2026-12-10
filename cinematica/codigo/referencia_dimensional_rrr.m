function referencia=referencia_dimensional_rrr()
% PAPEL DESTE ARQUIVO: Guarda escala dimensional e fontes oficiais de consulta do RRR.
% SE O PROFESSOR PERGUNTAR: Usar comprimentos UR5e nao transforma o modelo Z-Y-Y com pulso XYX
% em replica industrial; a tabela DH aqui e metadado de referencia.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% REFERENCIA_DIMENSIONAL_RRR Escala verificada na descricao oficial UR5e.
% Nao reproduz o UR5e: offsets, eixos do pulso e limites seguem o modelo
% didatico. Nao atribui massas/inercia ou limites industriais nao validados.
referencia.nome='UR5e — referencia dimensional simplificada';
referencia.comprimentos=[.1625;.425;.3922];
% Tabela DH do PDF fornecido (UR5e/UR7e, paginas PDF 6-7).
% Metadados para consulta: nao substituem a FK didatica nem seus limites.
referencia.dhA=[0;-.425;-.3922;0;0;0];
referencia.dhD=[.1625;0;0;.1333;.0997;.0996];
referencia.dhAlpha=[pi/2;0;0;pi/2;-pi/2;0];
referencia.alcanceUR5e=.850;
referencia.velocidadeMaxUR5e=pi;
referencia.cursoUR5e=2*pi;
referencia.documentoManual='https://github.com/BlackLotus127/Dinamica_Cinematica/blob/d0e11ca23b044490d4dc08578c482756041305a6/cinematica/docs/fontes/99404_UR5e_User_Manual_en_Global.pdf';
referencia.documentoDH='https://github.com/BlackLotus127/Dinamica_Cinematica/blob/d0e11ca23b044490d4dc08578c482756041305a6/cinematica/docs/fontes/Universal%20Robots%20-%20Par%C3%A2metros%20DH%20para%20c%C3%A1lculos%20de%20cinem%C3%A1tica%20e%20din%C3%A2mica.pdf';

referencia.fonte='https://github.com/UniversalRobots/Universal_Robots_ROS2_Description/blob/0eb1a861f7772fceb38510d90fa2f98ec668070c/config/ur5e/default_kinematics.yaml';
referencia.aviso='Dimensoes de referencia, nao uma replica: pulso XYX, offsets e limites sao didaticos.';
p=[.35;0;.35];l=referencia.comprimentos;r=hypot(p(1),p(2));u=l(1)-p(3);
q3=acos((r^2+u^2-l(2)^2-l(3)^2)/(2*l(2)*l(3)));
q2=atan2(u,r)-atan2(l(3)*sin(q3),l(2)+l(3)*cos(q3));
referencia.semente=[0;q2;q3];
end
