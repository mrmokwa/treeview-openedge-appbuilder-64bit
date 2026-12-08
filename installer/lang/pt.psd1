# Textos do instalador em português (Windows em pt-BR / pt-PT).
# Marcadores trocados na geração: __OEVER__, __OEVER_NODOT__. {0}, {1}: preenchidos com -f.
@{
  Product          = 'TreeView for AppBuilder 64-bit'
  VersionLabel     = 'versão'
  BannerName       = "TreeView`r`npara AppBuilder`r`n64-bit"
  BannerFor        = 'Para Progress OpenEdge __OEVER__'
  Back             = '< Voltar'
  Next             = 'Avançar >'
  Cancel           = 'Cancelar'
  Install          = 'Instalar'
  Uninstall        = 'Desinstalar'
  Finish           = 'Concluir'
  SetupTitle       = 'Instalação do {0}'
  ConfirmCancel    = 'Deseja cancelar a instalação do TreeView?'
  ProwinOpen       = "O AppBuilder (prowin) está aberto.`r`nFeche todas as sessões do Progress e clique em Repetir."

  OriginCmdLine    = 'informada na linha de comando (PROGRESSDIR)'
  OriginRegistry   = 'encontrada no registro do Windows'
  OriginEnv        = 'encontrada na variável de ambiente DLC'
  OriginDefault    = 'encontrada em uma pasta padrão'
  OriginShown      = 'Pasta {0}.'
  OriginNone       = 'Não encontrei o OpenEdge __OEVER__ automaticamente. Informe a pasta.'

  WelcomeTitle     = 'Bem-vindo ao assistente de instalação do TreeView'
  WelcomeText      = "Este assistente instala o {0}.`r`n`r`nNo AppBuilder 64-bit, os arquivos .p e .i abrem com uma caixa cinza vazia. O TreeView troca essa caixa por uma árvore com Procedure Settings, Definitions, Main Block, Procedures e Functions, como no AppBuilder 32-bit.`r`n`r`nFeche o AppBuilder e as sessões do Progress antes de instalar.`r`n`r`nClique em Avançar para continuar ou em Cancelar para sair."

  LicenseHeader    = 'Termos de licença'
  LicenseSub       = 'Licença de uso gratuito para todos.'
  LicenseIntro     = 'Leia os termos de licença a seguir. É preciso aceitá-los para instalar.'
  LicenseAccept    = 'Aceito os termos de licença'

  FolderHeader     = 'Pasta do Progress OpenEdge'
  FolderSub        = 'Onde o Progress OpenEdge __OEVER__ 64-bit está instalado?'
  FolderIntro      = 'O TreeView é gravado dentro da biblioteca do AppBuilder (gui\adeuib.pl) da instalação do Progress OpenEdge __OEVER__ 64-bit. Confira a pasta sugerida ou escolha outra.'
  FolderLabel      = 'Pasta de instalação do Progress OpenEdge __OEVER__:'
  Browse           = 'Procurar...'
  BrowseDesc       = 'Escolha a pasta de instalação do Progress OpenEdge __OEVER__ (a pasta que contém gui\adeuib.pl).'
  FolderNoLib      = 'Não há gui\adeuib.pl nesta pasta. Escolha a pasta onde o OpenEdge foi instalado (por exemplo C:\DLC__OEVER_NODOT__).'
  FolderBadVer     = "Versão não suportada: {0}`r`nO TreeView é compatível somente com o OpenEdge __OEVER__."
  FolderOk         = 'Progress OpenEdge encontrado: {0}'

  ReadyHeader      = 'Pronto para instalar'
  ReadySub         = 'Confira as informações antes de instalar.'
  ReadyIntro       = 'O assistente está pronto. Ao clicar em Instalar, ele vai:'
  ReadyList        = "•  guardar uma cópia de segurança de {0}\gui\adeuib.pl`r`n•  gravar adeuib\_rdwind.r (alterado) e adeuib\_tv64.r (novo) dentro dessa biblioteca`r`n•  copiar o código-fonte, a licença e o LEIAME para C:\Program Files\TreeViewAB64`r`n•  registrar o programa em Configurações > Aplicativos, para desinstalar"
  Important        = 'Importante'
  ImportantList    = "•  Compatível somente com o Progress OpenEdge __OEVER__ (64-bit).`r`n•  Depois de instalar uma nova versão ou atualização (service pack) do Progress, o TreeView pode parar de funcionar. Nesse caso, desinstale e instale de novo.`r`n•  Para desfazer: Configurações > Aplicativos > Aplicativos instalados > {0} > Desinstalar."

  DoneTitle        = 'Instalação concluída'
  DoneText         = "O {0} foi instalado no Progress OpenEdge em:`r`n{1}`r`n`r`nAbra um arquivo .p ou .i no AppBuilder 64-bit: no lugar da caixa cinza aparece a árvore com Procedure Settings, Definitions, Main Block, Procedures e Functions. Duplo clique em um item abre o Section Editor, e o campo Filter procura pelo nome.`r`n`r`nPara desfazer, use Configurações > Aplicativos > Aplicativos instalados > {0} > Desinstalar."

  RemoveTitle      = 'Desinstalar o TreeView'
  RemoveText       = "O assistente vai remover o {0} do Progress OpenEdge em:`r`n{1}`r`n`r`n•  devolve o adeuib\_rdwind.r original para gui\adeuib.pl`r`n•  retira o adeuib\_tv64.r da biblioteca`r`n•  apaga a cópia de segurança e a pasta do programa`r`n`r`nFeche o AppBuilder e todas as sessões do Progress antes de continuar.`r`n`r`nClique em Desinstalar para continuar."
  RemoveNoFolder   = '(pasta do Progress não registrada)'

  RemovedTitle     = 'Desinstalação concluída'
  RemovedText      = "O {0} foi removido.`r`n`r`nO arquivo gui\adeuib.pl do Progress voltou ao original, e a cópia de segurança e os arquivos do instalador foram apagados.`r`n`r`nO AppBuilder 64-bit volta a mostrar a janela padrão ao abrir arquivos .p e .i. Você pode instalar de novo quando quiser."
}
