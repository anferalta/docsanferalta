# Ensaio do instalador no VirtualBox

## VM Enterprise de avaliação

Depois de se confirmar que a primeira instalação era Windows Home, foi criada
a VM `AnferaltaDocs-Enterprise-Teste` (UUID
`c9f6a264-2ba8-4dde-b089-baee668fcf2d`), preservando a anterior.
Tem 4 GB de RAM, 2 processadores, EFI/TPM 2.0, rede NAT e um disco dinâmico
próprio de 64 GB, em `dist/virtualbox/AnferaltaDocs-Enterprise-Teste`.

Foi ligada a ISO Enterprise Evaluation x64 pt-BR descarregada pelo utilizador:
`26300.9457.260913-1737.26h2_ge_release_svc_refresh_CLIENTENTERPRISEEVAL_OEMRET_x64FRE_pt-br.iso`.
O ajuste `VBoxInternal/EM/ExitOptimizationEnabled=0` foi aplicado também nesta VM.

O anfitrião tem 8 GB de RAM. Usar apenas uma das VMs de 4 GB de cada vez.
Encerrar normalmente o Windows Home antes de iniciar a VM Enterprise.
Depois de instalar e atualizar o Enterprise, criar um snapshot próprio antes
de executar o instalador. O snapshot da VM Home não substitui esse ponto de recuperação.

### HTTPS exclusivo do laboratório

Foram preparados, sem instalar confiança, os ficheiros em
`dist/laboratorio-https` e o CD `dist/AnferaltaDocs-Ensaio-HTTPS.iso`.
O nome de teste é `docs.anferalta.test`. O certificado é autoassinado,
inclui SAN e utilização de servidor TLS e não pode emitir outros certificados.
O PFX tem uma palavra-passe aleatória guardada em `pfx-password.txt`, numa pasta
com ACL privada. Essa palavra-passe não está incluída no CD virtual.

A confiança e a resolução do nome ainda devem ser configuradas apenas no Windows
convidado, depois do snapshot e com intervenção do utilizador. Não alterar as
autoridades de confiança do anfitrião. O instalador deve continuar a validar a
cadeia e o nome; a aceitação deste certificado dentro da VM ainda não foi testada.
Este ensaio com confiança local não homologa a emissão nem a revogação de um
certificado empresarial. Reverter o snapshot depois do laboratório remove a
configuração de confiança feita no convidado.

## Máquina preparada em 17/11/2026

- Nome: AnferaltaDocs-Homologacao.
- Identificador: fefe428f-09e2-4b6c-bd53-b87963f1934f.
- Pasta: `dist/virtualbox/AnferaltaDocs-Homologacao`.
- Windows 11 x64, firmware EFI e TPM 2.0.
- 4096 MB de RAM, 2 processadores, disco virtual VDI dinâmico de 64 GB.
- Rede NAT; sem encaminhamento de portas configurado neste ensaio.
- Área de transferência e arrastar/largar desativados.
- ISO ligada: `C:/Users/Administrador/Downloads/Win11_24H2_Portuguese_x64.iso`.

As VMs antigas não foram alteradas. Nenhuma configuração do WAMP foi alterada.

## Preparar o Windows

1. Na janela da VM, iniciar o instalador da ISO. Se aparecer o pedido para arrancar pelo DVD, premir uma tecla dentro da janela.
2. Instalar uma edição Windows Pro, Enterprise ou Education abrangida pela licença do utilizador. A edição Home não cumpre o alvo atual do instalador.
3. Escolher apenas o disco virtual vazio de 64 GB desta VM. Não ligar discos físicos do anfitrião.
4. Concluir a aceitação da licença, as opções iniciais e a criação da conta diretamente na VM. Não partilhar palavras-passe na conversa.
5. Instalar atualizações e concluir os reinícios pendentes.
6. Chegando ao ambiente de trabalho, desligar o Windows normalmente e criar um snapshot com o nome `Windows-limpo`, antes de instalar a aplicação.

O Windows ainda não foi instalado ou homologado pelo simples arranque da VM. A instalação, a licença e a ativação são etapas próprias.

## Ensaio da aplicação

### Preparação confirmada em 18/11/2026

O utilizador confirmou a instalação do Windows. Foi criado o snapshot
`Windows-limpo-antes-AnferaltaDocs`, UUID `9dd4f279-565b-4951-aa76-99803f402571`,
antes de executar o instalador da aplicação. A edição do Windows e os reinícios
pendentes ainda precisam de confirmação dentro do convidado.

O EXE normal `dist/AnferaltaDocs-Setup.exe` foi reconstruído com o pacote de
aplicação validado em 16/11/2026. SHA-256:
`2c9c45e5799e19dad48c5d96c0886b8822f738658aace8a162f1e302ed77dc63`.
Continua sem assinatura Authenticode. Ainda não foi executado dentro da VM.

O domínio e o certificado HTTPS de ensaio continuam por preparar. Não aceitar
certificados inválidos nem usar credenciais de produção para contornar esta etapa.

Depois do snapshot, reconstruir o EXE normal com elevação e o pacote candidato a partir do código atual. A variante `Setup-Test.exe` é destinada a autotestes, não à homologação final de serviços.

Preparar o domínio e o certificado de teste segundo a política do instalador. Não reutilizar credenciais ou certificados de produção. Planear a validação de rede e HTTPS antes de executar a instalação de raiz; a rede NAT inicial destina-se a preparar o Windows e descarregar requisitos.

Seguir `homologacao-instalador-windows.md`, registando resultados, falhas e eventuais reinícios. Não contornar as verificações de certificado ou modificar o WAMP para libertar portas: as portas do convidado são independentes das do anfitrião.
