# How it works

## Why the gray box

When the AppBuilder opens a code-only file (`.p`, `.i`, no design window), the window is built by `adeuib/_rdwind.p`.

- **32-bit:** it runs `adeuib/_tview.w`, the tree based on the TreeView OCX.
- **64-bit** (outside Progress Developer Studio): it only runs `adeuib/_c64tv.p`, which shows the "TreeView not available in 64-bit" notice, and then creates a plain, empty window. That is the gray box.

So replacing `_tview.w` is not enough, because it is never called in 64-bit. `_rdwind.p` itself has to change.

## The `_rdwind.p` patch

See [`oe12.8/_rdwind.diff`](../oe12.8/_rdwind.diff). The patch applies when `PROCESS-ARCHITECTURE = 64`, OEIDE is not running and the file is not a WEB file. Before the `_c64tv.p` branch, `_rdwind.p` then:

1. runs `adeuib/_tv64.p PERSISTENT`;
2. calls `createTree(RECID(_P))`;
3. gets the window with `getWinHandle()` and uses it as `_h_win`.

If any step fails (`ON STOP/ERROR/ENDKEY UNDO, LEAVE`), it closes `_tv64.p` and follows the original path with the plain window. In the worst case you get the gray box again, and the AppBuilder keeps working.

## The tree: `_tv64.p`

Plain ABL: a dynamic window, a **Filter** field and a dynamic browse over the `ttNode` temp-table. The data comes from the AppBuilder shared temp-tables:

| Source | Use |
|---|---|
| `_P` (`uniwidg.i`) | `_P._u-recid` links the procedure to its window; `_P._tv-proc` receives the `_tv64.p` handle; `_P._SAVE-AS-FILE` becomes the column title |
| `_TRG` (`triggers.i`) | code sections: `_DEFINITIONS`, `_MAIN-BLOCK`, procedures and functions; skips `_STATUS = "DELETED"` |
| `_U` (`uniwidg.i`) | the file window (`_HANDLE`, `_LABEL`) |
| `sharvars.i` | `_h_uib`, `_h_win`, `_err_recid`, `_h_menu_win` |

Actions:

- **Double-click:** sets `_err_recid = RECID(_TRG)` and runs `call_sew IN _h_uib ("SE_ERROR")`, which opens the Section Editor on that section.
- **Procedure Settings...:** sets `_h_win = <window>` and runs `choose_proc_settings IN _h_uib`.

The AppBuilder talks to the tree through the handle in `_P._tv-proc`, using the same entry point names as `_tview.w`. So `_tv64.p` implements them:

- `createTree`, `refreshCurrent`, `addCodeNode`, `deleteCodeNode`, `renameCode`, `destroyObject`, `getWinHandle`, `setFilename`, and so on;
- empty stubs for what only applies to windows with widgets (SmartObjects, field mapping, etc.).

Details that took some work:

- The Section Editor calls `deleteCodeNode` and `renameCode` **before** it changes `_TRG`. In those calls the tree uses the parameters it receives instead of re-reading `_TRG`.
- `_qssuckr.p` calls `createTree` again after the whole file has been read.
- The Filter field has empty triggers for DEL and CTRL-X/C/V/Z. Otherwise the AppBuilder global shortcuts (`grptrig.i`, `ANYWHERE`) take those keys.
- `WINDOW-RESIZED` runs `adeuib/_rszwind.p` and then resizes the browse.

## Compiling

The ADE includes use names that start with `_`. Compiling needs the `-zn` startup parameter; without it you get error 257.

```bat
prowin.exe -zn -b -p oe12.8\compile.p -param <oe12.8 folder>
```

`compile.p` puts `<folder>\src` first in PROPATH and writes `<folder>\rcode\adeuib\_tv64.r` and `_rdwind.r`. In batch mode it also writes `compile.log`.

## Where it is installed

In `<DLC>\gui\adeuib.pl`, the AppBuilder library. It is a STANDARD library, and member names use backslashes (`adeuib\_rdwind.r`):

```bat
prolib adeuib.pl -replace adeuib\_rdwind.r
prolib adeuib.pl -add     adeuib\_tv64.r
```

This avoids any PROPATH dependency. To undo, put the original `_rdwind.r` back with `-replace` and remove `_tv64.r` with `-delete`. `prolib` does not compact the library, so the `.pl` stays slightly larger than the original, but its content is the original again.

## The MSI installer

Built on Linux with `wixl` (msitools). `wixl` has some limitations, each with a workaround:

| wixl limitation | Workaround |
|---|---|
| No MSI UI dialogs | The screens are PowerShell WinForms (`installer/ps/setup.ps1`) |
| No custom actions with Directory+ExeCommand | Type 50 custom action with the `CMDEXE` property |
| `Before`/`After` produce the wrong order | Explicit `Sequence` numbers |

Flow:

1. **Screens** (immediate, as the user). A JScript custom action (`installer/ui.js`, in the MSI Binary table) writes the assembled `setup.ps1` to `%TEMP%` and runs the 64-bit PowerShell (`Sysnative`), so it can read the 64-bit Progress registry keys.
   - It returns 1 (ok), 2 (cancelled by the user: the MSI ends cleanly, without error 1722) or 3 (failure).
   - With `/qn` it runs without screens and uses `PROGRESSDIR` or the suggested folder.
2. **Language:** the texts come from `installer/lang/<code>.psd1`, chosen by `(Get-UICulture).TwoLetterISOLanguageName`. English is the fallback, and missing keys fall back to English too.
3. **Folder page:** it suggests the OpenEdge folder from these sources, in order:
   - `HKLM\SOFTWARE\PSC\PROGRESS\<version>\Startup\DLC`;
   - the `DLC` variable;
   - common folders.

   It validates `gui\adeuib.pl`, the `version` file and that no `prowin` is running, then stores the choice in `%ProgramData%\TreeViewAB64\dlc.txt`.
4. **`treeview.cmd`** (deferred, as SYSTEM) makes the backup and runs `prolib`. On removal it does the reverse and deletes the folders.
5. The "complete" screens run after `InstallFinalize`.

Known pitfall: `WScript.Shell.Run(cmd, 0)` starts PowerShell hidden, and Windows applies that "hidden" state to the **first** window the process shows. The wizard window was invisible and the MSI hung. `setup.ps1` fixes this by showing and hiding a throw-away window first, and a timer forces `ShowWindow` on the main window.
