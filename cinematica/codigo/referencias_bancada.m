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
