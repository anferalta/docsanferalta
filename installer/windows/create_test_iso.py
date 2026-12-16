"""Build a read-only transfer CD. Includes no application data or secrets."""
from pathlib import Path
from hashlib import sha256
import io
import sys

ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'dist/iso-helper'))
import pycdlib

exe=ROOT/'dist/AnferaltaDocs-Setup.exe'
digest=sha256(exe.read_bytes()).hexdigest()
guide='''ANFERALTADOCS - ENSAIO WINDOWS ENTERPRISE

Este CD virtual contem apenas o EXE candidato e a sua integridade.
Nao contem passwords, certificados, contas ou documentos da instalacao existente.

1. Copiar AnferaltaDocs-Setup.exe e SHA256.txt para uma pasta na VM.
2. Concluir atualizacoes do Windows e reinicios pendentes.
3. Preparar dominio e certificado PFX de teste valido, com chave privada,
   nome DNS correspondente, cadeia confiavel e revogacao verificavel.
4. Executar o EXE como administrador na VM, aceitando pessoalmente o UAC.
5. Usar uma pasta nova, por exemplo C:\\AnferaltaDocs.
6. Usar apenas credenciais de ensaio. SMTP e configurado posteriormente.

Este candidato ainda nao tem assinatura Authenticode empresarial.
Nao e necessario desativar protecoes do Windows para o ensaio.
Nao utilizar a variante Setup-Test.exe para homologar servicos Windows.
Nao executar este EXE no anfitriao WAMP.

A preparacao do certificado e a execucao na VM ainda precisam de validacao.
'''
iso=pycdlib.PyCdlib()
iso.new(interchange_level=3,joliet=3,vol_ident='ANFERALTA_TESTE')
iso.add_file(str(exe),iso_path='/SETUP.EXE;1',joliet_path='/AnferaltaDocs-Setup.exe')
lab='--lab' in sys.argv
if lab:
    labroot=ROOT/'dist/laboratorio-https'
    for short,long in [('LAB.CER','docs.anferalta.test.cer'),('LAB.PFX','docs.anferalta.test.pfx'),('LAB.JSON','certificado-laboratorio.json')]:
        iso.add_file(str(labroot/long),iso_path='/'+short+';1',joliet_path='/'+long)
    guide+='''
CERTIFICADO DE LABORATORIO

O certificado incluido e autoassinado e exclusivo para docs.anferalta.test.
Nao e um certificado de producao. Nao e uma autoridade de certificacao.
Nao foi instalado no Windows anfitriao nem no Windows convidado.

A confianca deve ser configurada manualmente e apenas na VM de laboratorio.
Dentro da VM, abrir docs.anferalta.test.cer, escolher Instalar Certificado,
Computador Local e Autoridades de Certificacao de Raiz Fidedignas.
Rever e confirmar pessoalmente a alteracao de confianca.
Adicionar na VM o mapeamento 127.0.0.1 docs.anferalta.test ao ficheiro hosts.
Nao aplicar estas instrucoes ao Windows anfitriao.

O PFX esta protegido. A password nao esta neste CD nem na conversa.
Ficou no anfitriao, em dist/laboratorio-https/pfx-password.txt, com ACL privada.
Introduzir pessoalmente a password no assistente, sem a partilhar.

O instalador continua a validar o certificado. Se o recusar, parar e rever
o motivo; nao desativar a validacao de certificado para prosseguir.
Depois do ensaio, reverter a VM ao snapshot anterior para remover a confianca.
'''
for name,data in [('SHA256.TXT',(digest+'  AnferaltaDocs-Setup.exe\r\n').encode('ascii')),('LEIAME.TXT',guide.encode('utf-8'))]:
 stream=io.BytesIO(data)
 iso.add_fp(stream,len(data),iso_path='/'+name+';1',joliet_path='/'+name)
target=ROOT/('dist/AnferaltaDocs-Ensaio-HTTPS.iso' if lab else 'dist/AnferaltaDocs-Ensaio.iso')
if '--diagnostico' in sys.argv:
    target=ROOT/'dist/AnferaltaDocs-Ensaio-HTTPS-Diagnostico.iso'
if '--rewrite-fix' in sys.argv:
    target=ROOT/'dist/AnferaltaDocs-Ensaio-Retoma-1639.iso'
if '--iis-site-fix' in sys.argv:
    target=ROOT/'dist/AnferaltaDocs-Ensaio-Retoma-IIS.iso'
if '--iis-assembly-fix' in sys.argv:
    target=ROOT/'dist/AnferaltaDocs-Ensaio-Retoma-IIS-Assembly.iso'
iso.write(str(target));iso.close()
check=pycdlib.PyCdlib();check.open(str(target));buf=io.BytesIO()
check.get_file_from_iso_fp(buf,joliet_path='/AnferaltaDocs-Setup.exe');check.close()
assert sha256(buf.getvalue()).hexdigest()==digest
print(str(target));print('EXE SHA256: '+digest)
