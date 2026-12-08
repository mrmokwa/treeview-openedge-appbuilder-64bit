# Portar para uma nova versão do OpenEdge (ex.: OE 13)

O TreeView depende do fonte do AppBuilder **da versão exata**. O `_rdwind.p` alterado substitui o original, e o `_tv64.p` usa as temp-tables compartilhadas do AppBuilder. Numa versão nova, refaça os passos abaixo numa pasta nova (`oe13.0/`, por exemplo) e mantenha a `oe12.8/` como está.

## 0. Ainda é preciso?

Abra um `.p` no AppBuilder 64-bit da versão nova. Se a Progress já mostrar uma árvore no lugar da caixa cinza, o TreeView não é mais necessário.

## 1. Baixar o fonte do AppBuilder da versão nova

O fonte fica em https://github.com/progress/ADE, com um branch por versão (`release-12.8.x`, ...). Veja qual existe para a versão nova:

```sh
tools/baixar-fonte-ade.sh release-13.0.x /tmp/ade-13.0
tools/baixar-fonte-ade.sh release-12.8.x /tmp/ade-12.8   # base para comparar
```

O `tarball` do GitHub (codeload) pode estar bloqueado em alguns ambientes. O script baixa os arquivos um a um pelo `raw.githubusercontent.com`.

## 2. Comparar o que mudou

```sh
diff -u /tmp/ade-12.8/adeuib/_rdwind.p /tmp/ade-13.0/adeuib/_rdwind.p
for f in uniwidg.i layout.i triggers.i sharvars.i; do diff -u /tmp/ade-12.8/adeuib/$f /tmp/ade-13.0/adeuib/$f; done
```

O que conferir:

- **`_rdwind.p`:** se o trecho que roda `_c64tv.p` (o `if PROCESS-ARCHITECTURE = 64 ...`) ainda existe. O patch entra logo antes dele.
- **`uniwidg.i` / `triggers.i` / `sharvars.i`:** se os campos que o `_tv64.p` usa continuam com o mesmo nome e tipo:
  - `_P._u-recid`, `_P._tv-proc`, `_P._SAVE-AS-FILE`;
  - `_TRG._wRECID`, `_TRG._tSECTION`, `_TRG._tEVENT`, `_TRG._STATUS`;
  - `_U._HANDLE`, `_U._LABEL`, `_U._x-recid`, `_U._lo-recid`;
  - `_h_uib`, `_h_win`, `_err_recid`, `_h_menu_win`.
- Se as procedures internas do `_h_uib` usadas ainda existem: `call_sew` (com `"SE_ERROR"`) e `choose_proc_settings`. Procure em `adeuib/_uibmain.p` (ou no arquivo equivalente) da versão nova.
- Se o `_qssuckr.p` e o Section Editor ainda chamam a árvore pelos mesmos nomes (`createTree`, `addCodeNode`, `deleteCodeNode`, `renameCode`, ...). Procure por `_tv-proc` no fonte novo.

## 3. Montar a pasta da versão nova

```sh
cp -r oe12.8 oe13.0
rm -rf oe13.0/rcode
cp /tmp/ade-13.0/adeuib/{uniwidg.i,layout.i,triggers.i,sharvars.i,pre_proc.i,name-rec.i,uibhlp.i,windtrig.i,grptrig.i,ttobject.i} oe13.0/src/adeuib/
cp /tmp/ade-13.0/adecomm/oeideservice.i oe13.0/src/adecomm/
cp /tmp/ade-13.0/adeuib/_rdwind.p oe13.0/src/adeuib/_rdwind.p
cd oe13.0 && patch -p0 src/adeuib/_rdwind.p < _rdwind.diff   # se falhar, aplique o trecho à mão
```

Depois de aplicar à mão, gere o diff novo:

```sh
diff -u /tmp/ade-13.0/adeuib/_rdwind.p oe13.0/src/adeuib/_rdwind.p > oe13.0/_rdwind.diff
```

Os fontes ABL devem ficar em ISO-8859-1 (Latin-1).

## 4. Compilar e testar no Windows, com o OE da versão nova

```bat
C:\DLC130\bin\prowin.exe -zn -p <repo>\oe13.0\compila.p -param <repo>\oe13.0
```

Isso gera `oe13.0\rcode\adeuib\_tv64.r` e `_rdwind.r`. Para testar sem instalador:

```bat
set DLC=C:\DLC130
<repo>\oe13.0\instalar-manual.bat
```

O que testar:

- abrir um `.p` com procedures e functions;
- usar o filtro;
- dar duplo clique em Definitions, Main Block, uma procedure e uma function;
- abrir o Procedure Settings;
- criar, renomear e apagar uma procedure no Section Editor e ver a árvore acompanhar;
- fechar o arquivo e sair do AppBuilder.

Depois rode o `instalar-manual.bat` de novo, escolha **Remover** e confira se voltou ao original.

## 5. Gerar o MSI

```sh
python3 -I installer/build.py --oe 13.0 --versao 3.0.0
```

O `build.py` troca a versão em todas as telas e textos e na checagem do arquivo `version`. Também gera um `UpgradeCode` próprio para essa versão. Confira:

- **Registro:** o instalador procura `HKLM\SOFTWARE\PSC\PROGRESS\<versão>\Startup\DLC`. Confira o caminho no `regedit` da versão nova.
- **Arquivo `<DLC>\version`:** precisa conter a versão (ex. `13.0`).
- **Pasta padrão sugerida:** `C:\DLC<versão sem ponto>` (ex. `C:\DLC130`).
- **Limitação atual:** a pasta do programa (`C:\Program Files\TreeViewAB64`) e a do `%ProgramData%` têm o mesmo nome em todas as versões. Por enquanto, instale o TreeView em **uma** versão do OpenEdge por máquina. Para usar lado a lado, inclua a versão nesses nomes em `installer/treeview.wxs.in`, `installer/files/treeview.cmd` e `installer/ps/setup.ps1`.

## 6. Atualizar o repositório

- Acrescente a linha da versão nova na tabela de compatibilidade do `README.md` e no `NOTICE`.
- Publique o MSI em uma Release (`TreeViewAB64-OE13.0-3.0.0.msi`).
