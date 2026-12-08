TreeView for AppBuilder 64-bit - version __PRODVER__ - for Progress OpenEdge __OEVER__ (64-bit)
https://github.com/mrmokwa/treeview-openedge-appbuilder-64bit

WHAT IT DOES
In the 64-bit AppBuilder, .p and .i files open with an empty gray box.
TreeView replaces it with a tree showing Procedure Settings, Definitions,
Main Block, Procedures and Functions, like the 32-bit AppBuilder.
Double-click opens the Section Editor; the Filter field searches by name.

INSTALLATION
The wizard shows the license terms (free for everyone) and asks for the
OpenEdge __OEVER__ folder, suggested when found (registry
HKLM\SOFTWARE\PSC\PROGRESS\__OEVER__\Startup, DLC variable or C:\DLC__OEVER_NODOT__).
The screens follow the Windows language (Portuguese or English).
Close the AppBuilder (prowin) before installing or uninstalling.
Silent install:
  msiexec /i TreeViewAB64-OE__OEVER__-__PRODVER__.msi /qn PROGRESSDIR="C:\DLC__OEVER_NODOT__"

WHAT IS CHANGED IN PROGRESS
Writes adeuib\_rdwind.r (modified) and adeuib\_tv64.r (new) into
<DLC>\gui\adeuib.pl. It first keeps:
  <DLC>\gui\adeuib.pl.treeview-backup     copy of the original library
  C:\Program Files\TreeViewAB64\original\adeuib\_rdwind.r
The chosen folder is stored in %ProgramData%\TreeViewAB64\dlc.txt.
Log: %ProgramData%\TreeViewAB64\install.log

UNINSTALL
Settings > Apps > Installed apps > TreeView for AppBuilder 64-bit >
Uninstall (or msiexec /x). Restores the original _rdwind.r, removes
_tv64.r and deletes the backups and program folders.
Log: %SystemRoot%\Temp\TreeViewAB64-uninstall.log

COMPATIBILITY
Progress OpenEdge __OEVER__ (64-bit) only; the installer refuses other versions.
After installing a new Progress version or service pack, TreeView may stop
working: uninstall and install it again.

SOURCE AND LICENSE
Free for everyone: see LICENSE.txt. Source in src\ (recompile with
prowin.exe -zn -p compile.p). _rdwind.p and the includes come from the
AppBuilder __OEVER__ (github.com/progress/ADE, Apache License 2.0,
LICENSE-Apache-2.0.txt).
Progress, OpenEdge and AppBuilder are trademarks of Progress Software
Corporation. This project is not affiliated with Progress Software.
