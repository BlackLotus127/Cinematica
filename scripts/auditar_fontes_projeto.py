"""Audit of implementation presence and source identity, not MATLAB execution."""
import hashlib
import json
import re
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
files=sorted([*ROOT.glob('*.m'),*(ROOT/'cinematica').glob('*.m'),*(ROOT/'dinamica').glob('*.m'),*(ROOT/'integracao').glob('*.m')])
manifest={str(p.relative_to(ROOT)):hashlib.sha256(p.read_bytes()).hexdigest() for p in files}
# Primary function identity, including the intentional compatibility wrappers.
functions={}
for p in files:
    s=p.read_text(encoding='utf-8-sig')
    match=re.search(r'^function\s+(?:\[[^\]]*\]\s*=\s*|\w+\s*=\s*)?(\w+)\s*(?:\(|\n|$)',s,re.M)
    if match:
        name=match.group(1)
        assert name==p.stem,(str(p),name)
        functions.setdefault(name,[]).append(str(p.relative_to(ROOT)))
duplicates={k:v for k,v in functions.items() if len(v)>1}
assert duplicates=={'app_stewart':['cinematica/app_stewart.m','dinamica/app_stewart.m']},duplicates
runner=(ROOT/'auditar_projeto.m').read_text()
requirements=re.findall(r"'([^'\n]+)'\s*,\s*'((?:cinematica|dinamica|integracao)/[^'\n]+\.m)'",runner)
assert len(requirements)>=20
for item,p in requirements:assert (ROOT/p).is_file(),(item,p)
# Source contracts document routing. Actual runtime is tested by MATLAB suites.
contracts={
 'ponte_serial_exata':('integracao/calcular_integracao.m','modelo_cinematica_dinamica(out.cfg,n,f)'),
 'geometria_recusada':('integracao/calcular_integracao.m','integracao:Geometria'),
 'pernas_encaminhadas':('integracao/calcular_integracao.m',"if isfield(f,'pernas'),p.pernas=f.pernas;end"),
 'rrr6_sem_expansao_global':('dinamica/calcular_simbolico_dinamica.m',"rrr6_simbolico_parametrico('canonico'"),
 'pernas_contribuem_M_G_P':('dinamica/nucleo_stewart.m','s.M=s.M+s.pernas.M;s.G=s.G+s.pernas.G;s.P=s.P+s.pernas.P'),
 'passos_professor_exportados':('integracao/calcular_integracao.m','resultado.etapas='),
 'workspace_lado_a_lado':('cinematica/visualizar_workspace.m',"area.ColumnWidth={'1.2x','1x'}"),
 'teste_simbolico_caminho_autonomo':('dinamica/testar_rrr6_parametrico.m',"addpath(fullfile(raiz,'integracao'),'-begin')"),
 'gui_testada_opcionalmente':('auditar_projeto.m',"if incluirInterface"),
 'nao_executado_nao_aprovado':('auditar_projeto.m',"~any(strcmp(estados,'nao_executado'))"),
}
for name,(p,needle) in contracts.items():
    assert needle in (ROOT/p).read_text(),name
report=dict(limite='Presenca/identidade/contratos de fonte; nao executa MATLAB, checkcode ou GUI.',arquivos_m=len(files),funcoes_primarias=len(functions),duplicatas_intencionais=duplicates,requisitos=[dict(item=i,arquivo=p,presente=True) for i,p in requirements],contratos={k:True for k in contracts},sha256=manifest)
out=ROOT/'docs/evidencias/auditoria_fontes_projeto.json';out.write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
print(f'Fontes: {len(files)} arquivos MATLAB; {len(requirements)} itens rastreados; {len(contracts)} contratos. Unica duplicata: wrapper app_stewart.')
