# Porting to a new OpenEdge version (e.g. OE 13)

TreeView depends on the AppBuilder source of the **exact version**. The patched `_rdwind.p` replaces the original one, and `_tv64.p` uses the AppBuilder shared temp-tables. For a new version, repeat the steps below in a new folder (for example `oe13.0/`) and leave `oe12.8/` as it is.

## 0. Is it still needed?

Open a `.p` in the 64-bit AppBuilder of the new version. If Progress already shows a tree instead of the gray box, TreeView is no longer needed.

## 1. Get the AppBuilder source of the new version

The source is at https://github.com/progress/ADE, with one branch per version (`release-12.8.x`, ...). Check which branch exists for the new version:

```sh
tools/fetch-ade-source.sh release-13.0.x /tmp/ade-13.0
tools/fetch-ade-source.sh release-12.8.x /tmp/ade-12.8   # baseline to compare
```

The GitHub tarball (codeload) may be blocked in some environments, so the script downloads the files one by one from `raw.githubusercontent.com`.

## 2. Compare what changed

```sh
diff -u /tmp/ade-12.8/adeuib/_rdwind.p /tmp/ade-13.0/adeuib/_rdwind.p
for f in uniwidg.i layout.i triggers.i sharvars.i; do diff -u /tmp/ade-12.8/adeuib/$f /tmp/ade-13.0/adeuib/$f; done
```

Things to check:

- **`_rdwind.p`:** whether the block that runs `_c64tv.p` (`if PROCESS-ARCHITECTURE = 64 ...`) still exists. The patch goes right before it.
- **`uniwidg.i` / `triggers.i` / `sharvars.i`:** whether the fields `_tv64.p` uses still have the same names and types:
  - `_P._u-recid`, `_P._tv-proc`, `_P._SAVE-AS-FILE`;
  - `_TRG._wRECID`, `_TRG._tSECTION`, `_TRG._tEVENT`, `_TRG._STATUS`;
  - `_U._HANDLE`, `_U._LABEL`, `_U._x-recid`, `_U._lo-recid`;
  - `_h_uib`, `_h_win`, `_err_recid`, `_h_menu_win`.
- Whether the `_h_uib` internal procedures it uses still exist: `call_sew` (with `"SE_ERROR"`) and `choose_proc_settings`. Look in `adeuib/_uibmain.p`, or its equivalent in the new version.
- Whether `_qssuckr.p` and the Section Editor still call the tree by the same names (`createTree`, `addCodeNode`, `deleteCodeNode`, `renameCode`, ...). Search the new source for `_tv-proc`.

## 3. Create the new version folder

```sh
cp -r oe12.8 oe13.0
rm -rf oe13.0/rcode
cp /tmp/ade-13.0/adeuib/{uniwidg.i,layout.i,triggers.i,sharvars.i,pre_proc.i,name-rec.i,uibhlp.i,windtrig.i,grptrig.i,ttobject.i} oe13.0/src/adeuib/
cp /tmp/ade-13.0/adecomm/oeideservice.i oe13.0/src/adecomm/
cp /tmp/ade-13.0/adeuib/_rdwind.p oe13.0/src/adeuib/_rdwind.p
cd oe13.0 && patch -p0 src/adeuib/_rdwind.p < _rdwind.diff   # if it fails, apply the block by hand
```

Then regenerate the diff:

```sh
diff -u --label _rdwind.p.orig --label src/adeuib/_rdwind.p /tmp/ade-13.0/adeuib/_rdwind.p oe13.0/src/adeuib/_rdwind.p > oe13.0/_rdwind.diff
```

Keep ABL sources in ISO-8859-1 (Latin-1).

## 4. Compile and test on Windows with the new OpenEdge

```bat
C:\DLC130\bin\prowin.exe -zn -b -p <repo>\oe13.0\compile.p -param <repo>\oe13.0
type <repo>\oe13.0\compile.log
```

This produces `oe13.0\rcode\adeuib\_tv64.r` and `_rdwind.r`. To test without the MSI:

```bat
set DLC=C:\DLC130
<repo>\oe13.0\install-manual.bat install
```

Test checklist:

- open a `.p` with procedures and functions;
- use the filter;
- double-click Definitions, Main Block, a procedure and a function;
- open Procedure Settings;
- create, rename and delete a procedure in the Section Editor and check that the tree follows;
- close the file and exit the AppBuilder.

Then run `install-manual.bat remove` and check that everything is back to the original.

## 5. Build the MSI

```sh
python3 -I installer/build.py --oe 13.0 --version 3.0.0
```

`build.py` replaces the version in every screen and text and in the `version` file check. It also generates a separate `UpgradeCode` for that OpenEdge version. Check:

- **Registry:** the installer looks for `HKLM\SOFTWARE\PSC\PROGRESS\<version>\Startup\DLC`. Confirm the path in `regedit` on the new version.
- **`<DLC>\version` file:** it must contain the version (e.g. `13.0`).
- **Default folder suggested:** `C:\DLC<version without dot>` (e.g. `C:\DLC130`).
- **Current limitation:** the program folder (`C:\Program Files\TreeViewAB64`) and the `%ProgramData%` folder have the same name for every version. For now, install TreeView on **one** OpenEdge version per machine. To support side-by-side installs, include the version in those names in:
  - `installer/treeview.wxs.in`;
  - `installer/files/treeview.cmd`;
  - `installer/ps/setup.ps1`.

## 6. Update the repository

- Add the new version to the compatibility table in `README.md` and to `NOTICE`.
- Publish the MSI in a Release (`TreeViewAB64-OE13.0-3.0.0.msi`).
