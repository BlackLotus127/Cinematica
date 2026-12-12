function ref=referencias_bancada(tipo)
% PAPEL DESTE ARQUIVO: Define valores iniciais didaticos por arquitetura e suas fontes.
% SE O PROFESSOR PERGUNTAR: Valores de bancada sao hipoteses de demonstracao; nao devem ser
% apresentados como medidas certificadas de um fabricante.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% REFERENCIAS_BANCADA Escalas identificadas; nao replica um modelo industrial.
% q prismatica e deslocamento assinado em relacao ao zero de montagem.
ref.lPulso=.04;ref.lEfetuador=.06;
ref.aviso='Escala didatica de bancada; massas e limites nao certificados.';
ref.fonte='';ref.nomeFonte='Hipotese didatica';
switch char(tipo)
    case 'Antropomorfico RRR'
        ref=referencia_dimensional_rrr();
    case 'Cartesiano PPP'
        ref.lPulso=.05;ref.lEfetuador=.10;
        ref.l=[0;0;0];ref.qInicial=[.35;0;.35];
        ref.qmin=[-.40;-.40;0];ref.qmax=[.40;.40;.50];
        ref.nomeFonte='Escala XYZ 800 x 800 x 500 mm, igus (origem escolhida no simulador)';
        ref.fonte='https://www.igus.com/automation/gantry-robots';
    case 'Cilindrico RPP'
        ref.l=[.30;0;0];ref.qInicial=[0;0;.35];
        ref.qmin=[-pi;-.25;.025];ref.qmax=[pi;.35;.60];
    case 'Esferico RRP'
        ref.l=[.30;.25;0];ref.qInicial=[0;0;.10];
        ref.qmin=[-pi;-pi/2;-.15];ref.qmax=[pi;pi/2;.40];
    case 'SCARA RRP'
        ref.lPulso=.02;ref.lEfetuador=.02;
        ref.l=[.30;.235;.275];
        ref.nomeFonte='Bracos 235/275 mm, referencia Yamaha YK510XE-10; altura e cursos didaticos';
        ref.fonte='https://global.yamaha-motor.com/business/robot/lineup/ykxg/yk-xe/spec/';ref.qInicial=[-.8;2;0];
        ref.qmin=[-pi;-pi;-.25];ref.qmax=[pi;pi;.20];
    otherwise
        error('Referencia de bancada inexistente para %s.',char(tipo));
end
end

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
