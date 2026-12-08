# TreeView para AppBuilder 64-bit (Progress OpenEdge)

No **AppBuilder 64-bit** do Progress OpenEdge, um arquivo de código (`.p`, `.i`) abre com uma **caixa cinza vazia**. O AppBuilder 32-bit mostrava ali uma árvore com as seções do programa. Este projeto traz essa árvore de volta para o 64-bit:

- **Procedure Settings...** (abre o diálogo de propriedades do procedimento)
- **Definitions** e **Main Block**
- **Procedures** e **Functions**, agrupadas e com contagem
- **Filtro** por nome, e **duplo clique** para abrir a seção no Section Editor

A árvore é feita em ABL puro, com um browse dinâmico, sem OCX. Ela é gravada dentro da biblioteca do próprio AppBuilder (`gui\adeuib.pl`), então **não depende de PROPATH**.

> Projeto independente, **não oficial**. Não é produto da Progress Software Corporation nem é suportado por ela. Progress, OpenEdge e AppBuilder são marcas da Progress Software Corporation.

## Compatibilidade

| OpenEdge | Situação | Pasta |
|---|---|---|
| 12.8 (64-bit) | Testado (12.8.12) | [`oe12.8/`](oe12.8) |
| 13.x | Ainda não feito. Veja [docs/nova-versao-openedge.md](docs/nova-versao-openedge.md) | — |

O código é derivado do fonte do AppBuilder **daquela versão**. Por isso cada versão do OpenEdge tem a sua pasta, e o instalador recusa outras versões. Depois de um service pack ou de uma nova versão do Progress, o TreeView pode parar de funcionar. Nesse caso, desinstale e instale de novo, ou gere uma versão nova.

## Instalação

1. Baixe o `TreeViewAB64-OE12.8-<versão>.msi` em [Releases](../../releases), ou gere o MSI você mesmo (veja abaixo).
2. Feche o AppBuilder e todas as sessões do Progress (`prowin`).
3. Abra o MSI e siga o assistente: boas-vindas, licença, pasta do Progress (sugerida automaticamente) e resumo.

| | | |
|---|---|---|
| ![Boas-vindas](docs/img/01-boas-vindas.png) | ![Licença](docs/img/02-licenca.png) | ![Pasta do Progress](docs/img/03-pasta-progress.png) |
| ![Pronto para instalar](docs/img/04-pronto-para-instalar.png) | ![Concluído](docs/img/05-instalacao-concluida.png) | ![Aplicativos](docs/img/06-aplicativos-windows.png) |

Instalação silenciosa:

```bat
msiexec /i TreeViewAB64-OE12.8-2.0.1.msi /qn PROGRESSDIR="C:\DLC128"
```

O que a instalação faz:

- guarda uma cópia de `<DLC>\gui\adeuib.pl` em `adeuib.pl.treeview-backup` e o `_rdwind.r` original;
- troca `adeuib\_rdwind.r` e adiciona `adeuib\_tv64.r` dentro de `adeuib.pl`, usando `prolib`;
- copia o fonte, a licença e o LEIAME para `C:\Program Files\TreeViewAB64`.

Log: `%ProgramData%\TreeViewAB64\instalacao.log`.

## Desinstalação

Use **Configurações > Aplicativos > TreeView para AppBuilder 64-bit > Desinstalar** (ou `msiexec /x`). A desinstalação devolve o `_rdwind.r` original, retira o `_tv64.r` e apaga os backups e as pastas do programa.

| | |
|---|---|
| ![Desinstalar](docs/img/07-desinstalar.png) | ![Desinstalação concluída](docs/img/08-desinstalacao-concluida.png) |

Log: `%SystemRoot%\Temp\TreeViewAB64-desinstalacao.log`.

## Instalação manual (sem MSI)

`oe12.8\instalar-manual.bat` compila o fonte (`compila.p`) e grava o resultado no `adeuib.pl`, com um menu de instalar, remover e status. Rode-o como administrador se a pasta do Progress for protegida. Ele usa a variável `DLC`, e o padrão é `C:\DLC128`.

## Estrutura do repositório

```
oe12.8/                  código para o OpenEdge 12.8
  src/adeuib/_tv64.p     a árvore (novo)
  src/adeuib/_rdwind.p   _rdwind.p do AppBuilder 12.8 com o patch
  src/adeuib/*.i, src/adecomm/*.i   includes do AppBuilder 12.8 (só para compilar)
  _rdwind.diff           o patch aplicado ao _rdwind.p original
  compila.p              compila os dois programas (precisa de -zn)
  rcode/adeuib/*.r       r-code compilado no 12.8.12 (vai no MSI)
  instalar-manual.bat    instalador sem MSI
installer/               gerador do MSI (wixl, roda no Linux)
  build.py               monta o MSI para uma versão: --oe 12.8 --versao 2.0.1
  treeview.wxs.in        modelo do MSI
  telas.js               custom actions (JScript) que chamam as telas
  ps/setup.ps1           telas do assistente (PowerShell + WinForms)
  files/                 treeview.cmd (grava no adeuib.pl), LEIAME, LICENCA
  assets/                ícone (gerado por icon.py)
docs/                    como funciona, como portar para outra versão, imagens
tools/baixar-fonte-ade.sh  baixa o fonte do AppBuilder de uma versão
```

## Gerar o MSI

Num Linux com `wixl` (Debian/Ubuntu: `apt install wixl msitools`) e Python 3:

```sh
python3 -I installer/build.py --oe 12.8 --versao 2.0.1
# gera build/TreeViewAB64-OE12.8-2.0.1.msi
```

O MSI usa o r-code que já está em `oe12.8/rcode`. Se mudar o fonte, recompile no Windows, com o OpenEdge da mesma versão:

```bat
C:\DLC128\bin\prowin.exe -zn -p <repo>\oe12.8\compila.p -param <repo>\oe12.8
```

## Como funciona

Veja [docs/como-funciona.md](docs/como-funciona.md).

## Nova versão do OpenEdge (OE 13)

Veja o passo a passo em [docs/nova-versao-openedge.md](docs/nova-versao-openedge.md).

## Licença

Gratuito para todos: veja [LICENSE](LICENSE). Os arquivos do AppBuilder em `oe*/src` (incluindo o `_rdwind.p` modificado) vêm de [progress/ADE](https://github.com/progress/ADE) e seguem a [Licença Apache 2.0](LICENSE-Apache-2.0.txt); veja [NOTICE](NOTICE).
