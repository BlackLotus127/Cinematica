function M = massa_simbolica_composta(passos,massas,centros,inercias)
% CRBA para cadeia serial em eixos locais. Equivale a soma dos Jacobianos.
% Mantem massa/primeiro momento separados, cancelando rotacoes ortogonais
% analiticamente em vez de expandir J'J com muitas identidades trigonometricas.
n=numel(massas);mc=massas;hc=cell(n,1);Ic=hc;M=sym(zeros(n));Id=sym(eye(3));
for i=1:n
 c=centros{i};hc{i}=massas{i}*c;
 Ic{i}=inercias{i}+massas{i}*((c.'*c)*Id-c*c.');
end
for i=n:-1:1
 Sv=passos{i}.Sv;Sw=passos{i}.Sw;
 f=mc{i}*Sv-cross(hc{i},Sw);mom=cross(hc{i},Sv)+Ic{i}*Sw;
 M(i,i)=Sv.'*f+Sw.'*mom;
 for j=i-1:-1:1
  R=passos{j+1}.R;t=passos{j+1}.tp;
  f=R*f;mom=R*mom+cross(t,f);
  M(j,i)=passos{j}.Sv.'*f+passos{j}.Sw.'*mom;M(i,j)=M(j,i);
 end
 if i>1
  R=passos{i}.R;t=passos{i}.tp;rh=R*hc{i};
  Ic{i-1}=Ic{i-1}+R*Ic{i}*R.'+mc{i}*(passos{i}.t2*Id-t*t.') ...
   +2*(passos{i}.tl.'*hc{i})*Id-t*rh.'-rh*t.';
  hc{i-1}=hc{i-1}+rh+mc{i}*t;mc{i-1}=mc{i-1}+mc{i};
 end
end
end
