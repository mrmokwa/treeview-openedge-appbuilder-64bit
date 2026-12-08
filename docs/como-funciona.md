# Como funciona

## Por que aparece a caixa cinza

Quando o AppBuilder abre um arquivo de código (`.p`, `.i`, sem janela de design), quem monta a janela é o `adeuib/_rdwind.p`.

- **32-bit:** ele roda `adeuib/_tview.w`, a árvore baseada no TreeView OCX.
- **64-bit** (fora do Progress Developer Studio): ele roda só `adeuib/_c64tv.p`, que mostra o aviso "TreeView não disponível no 64-bit", e depois cria uma janela simples, vazia. Essa é a caixa cinza.

Por isso não basta trocar o `_tview.w`, que nem é chamado no 64-bit. É preciso mudar o `_rdwind.p`.

## O patch no `_rdwind.p`

Veja [`oe12.8/_rdwind.diff`](../oe12.8/_rdwind.diff). Antes do ramo do `_c64tv.p`, quando `PROCESS-ARCHITECTURE = 64`, o OEIDE não está rodando e o arquivo não é WEB, o `_rdwind.p`:

1. roda `adeuib/_tv64.p PERSISTENT`;
2. chama `createTree(RECID(_P))`;
3. pega a janela com `getWinHandle()` e usa como `_h_win`.

Se qualquer passo falhar (`ON STOP/ERROR/ENDKEY UNDO, LEAVE`), fecha o `_tv64.p` e segue o caminho original, com a janela simples. Ou seja, no pior caso o comportamento volta a ser o da caixa cinza, sem quebrar o AppBuilder.

## A árvore: `_tv64.p`

É ABL puro: uma janela dinâmica, um campo **Filtro** e um browse dinâmico sobre a temp-table `ttNode`. Os dados vêm das temp-tables compartilhadas do AppBuilder:

| Origem | Uso |
|---|---|
| `_P` (`uniwidg.i`) | `_P._u-recid` liga o procedimento à janela; `_P._tv-proc` recebe o handle do `_tv64.p`; `_P._SAVE-AS-FILE` vira o título |
| `_TRG` (`triggers.i`) | as seções de código: `_DEFINITIONS`, `_MAIN-BLOCK`, procedures e functions; ignora `_STATUS = "DELETED"` |
| `_U` (`uniwidg.i`) | a janela do arquivo (`_HANDLE`, `_LABEL`) |
| `sharvars.i` | `_h_uib`, `_h_win`, `_err_recid`, `_h_menu_win` |

Ações:

- **Duplo clique:** `_err_recid = RECID(_TRG)` e `RUN call_sew IN _h_uib ("SE_ERROR")`, que abre o Section Editor na seção.
- **Procedure Settings...:** `_h_win = <janela>` e `RUN choose_proc_settings IN _h_uib`.

O AppBuilder conversa com a árvore pelo handle em `_P._tv-proc`, com os mesmos nomes de entrada do `_tview.w`. Por isso o `_tv64.p` implementa:

- `createTree`, `refreshCurrent`, `addCodeNode`, `deleteCodeNode`, `renameCode`, `destroyObject`, `getWinHandle`, `setFilename`, entre outros;
- stubs vazios para o que só faz sentido em janelas com widgets (SmartObjects, field mapping etc.).

Detalhes que deram trabalho:

- O Section Editor chama `deleteCodeNode` e `renameCode` **antes** de alterar o `_TRG`. Por isso, nessas chamadas a árvore usa os parâmetros recebidos, e não relê o `_TRG`.
- `_qssuckr.p` chama `createTree` de novo depois de ler o arquivo inteiro.
- O campo Filtro tem triggers vazios para DEL e CTRL-X/C/V/Z. Sem eles, os atalhos globais do AppBuilder (`grptrig.i`, `ANYWHERE`) capturam essas teclas.
- O `WINDOW-RESIZED` usa `adeuib/_rszwind.p` e depois redimensiona o browse.

## Compilação

Os includes do ADE usam nomes que começam com `_`. Para compilar, é preciso o parâmetro de sessão `-zn`; sem ele dá o erro 257:

```bat
prowin.exe -zn -p oe12.8\compila.p -param <pasta oe12.8>
```

O `compila.p` põe `<pasta>\src` na frente do PROPATH e gera `<pasta>\rcode\adeuib\_tv64.r` e `_rdwind.r`.

## Onde é instalado

Em `<DLC>\gui\adeuib.pl`, a biblioteca do AppBuilder, que é uma biblioteca STANDARD. Os nomes dos membros usam barra invertida (`adeuib\_rdwind.r`):

```bat
prolib adeuib.pl -replace adeuib\_rdwind.r
prolib adeuib.pl -add     adeuib\_tv64.r
```

Assim não depende do PROPATH. Para desfazer, volta-se o `_rdwind.r` original com `-replace` e o `_tv64.r` sai com `-delete`. O `prolib` não compacta a biblioteca, então o `.pl` fica um pouco maior do que o original, mas o conteúdo volta a ser o mesmo.

## O instalador MSI

Gerado no Linux com `wixl` (msitools). O `wixl` tem limitações, e cada uma foi contornada:

| Limitação do wixl | Solução |
|---|---|
| Não tem diálogos de UI do MSI | As telas são WinForms em PowerShell (`installer/ps/setup.ps1`) |
| Não aceita custom action com Directory+ExeCommand | Custom action tipo 50, com a propriedade `CMDEXE` |
| `Before`/`After` saem na ordem errada | `Sequence` explícito |

Fluxo:

1. **Telas** (imediatas, como o usuário). Uma custom action JScript (`installer/telas.js`, no Binary do MSI) grava o `setup.ps1` no `%TEMP%` e roda o PowerShell 64-bit (`Sysnative`), para ler o registro 64-bit do Progress.
   - Retorna 1 (ok), 2 (o usuário cancelou: o MSI termina limpo, sem o erro 1722) ou 3 (falha).
   - Em `/qn`, roda sem telas e usa `PROGRESSDIR` ou a pasta sugerida.
2. A tela da pasta sugere a pasta do OpenEdge nesta ordem:
   - `HKLM\SOFTWARE\PSC\PROGRESS\<versão>\Startup\DLC`;
   - a variável `DLC`;
   - pastas comuns.

   Ela valida `gui\adeuib.pl`, o arquivo `version` e se há `prowin` aberto, e grava a escolha em `%ProgramData%\TreeViewAB64\dlc.txt`.
3. **`treeview.cmd`** (deferred, como SYSTEM) faz o backup e roda o `prolib`. Na remoção, faz o inverso e apaga as pastas.
4. As telas de "concluído" rodam depois do `InstallFinalize`.

Armadilha conhecida: o `WScript.Shell.Run(cmd, 0)` inicia o PowerShell oculto, e o Windows aplica esse "oculto" à **primeira** janela que o processo mostrar. A tela do instalador ficava invisível e o MSI travava. O `setup.ps1` resolve isso mostrando e escondendo uma janela descartável antes, e um timer força o `ShowWindow` da tela principal.
