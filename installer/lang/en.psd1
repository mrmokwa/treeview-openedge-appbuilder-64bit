# English installer texts (fallback for every Windows language without its own file).
# Markers replaced at build time: __OEVER__ (OpenEdge version), __OEVER_NODOT__.
# Runtime placeholders: {0}, {1} ... (filled with -f).
@{
  Product          = 'TreeView for AppBuilder 64-bit'
  VersionLabel     = 'version'
  BannerName       = "TreeView`r`nfor AppBuilder`r`n64-bit"
  BannerFor        = 'For Progress OpenEdge __OEVER__'
  Back             = '< Back'
  Next             = 'Next >'
  Cancel           = 'Cancel'
  Install          = 'Install'
  Uninstall        = 'Uninstall'
  Finish           = 'Finish'
  SetupTitle       = '{0} Setup'
  ConfirmCancel    = 'Do you want to cancel the TreeView setup?'
  ProwinOpen       = "The AppBuilder (prowin) is open.`r`nClose all Progress sessions and click Retry."

  OriginCmdLine    = 'given on the command line (PROGRESSDIR)'
  OriginRegistry   = 'found in the Windows registry'
  OriginEnv        = 'found in the DLC environment variable'
  OriginDefault    = 'found in a default folder'
  OriginShown      = 'Folder {0}.'
  OriginNone       = 'OpenEdge __OEVER__ was not found automatically. Enter the folder.'

  WelcomeTitle     = 'Welcome to the TreeView Setup Wizard'
  WelcomeText      = "This wizard installs {0}.`r`n`r`nIn the 64-bit AppBuilder, .p and .i files open with an empty gray box. TreeView replaces it with a tree showing Procedure Settings, Definitions, Main Block, Procedures and Functions, like the 32-bit AppBuilder.`r`n`r`nClose the AppBuilder and any Progress sessions before installing.`r`n`r`nClick Next to continue or Cancel to exit."

  LicenseHeader    = 'License terms'
  LicenseSub       = 'Free license for everyone.'
  LicenseIntro     = 'Please read the following license terms. You must accept them to install.'
  LicenseAccept    = 'I accept the license terms'

  FolderHeader     = 'Progress OpenEdge folder'
  FolderSub        = 'Where is Progress OpenEdge __OEVER__ 64-bit installed?'
  FolderIntro      = 'TreeView is written into the AppBuilder library (gui\adeuib.pl) of the Progress OpenEdge __OEVER__ 64-bit installation. Check the suggested folder or choose another one.'
  FolderLabel      = 'Progress OpenEdge __OEVER__ installation folder:'
  Browse           = 'Browse...'
  BrowseDesc       = 'Choose the Progress OpenEdge __OEVER__ installation folder (the folder that contains gui\adeuib.pl).'
  FolderNoLib      = 'There is no gui\adeuib.pl in this folder. Choose the folder where OpenEdge is installed (for example C:\DLC__OEVER_NODOT__).'
  FolderBadVer     = "Unsupported version: {0}`r`nTreeView is compatible only with OpenEdge __OEVER__."
  FolderOk         = 'Progress OpenEdge found: {0}'

  ReadyHeader      = 'Ready to install'
  ReadySub         = 'Review the information before installing.'
  ReadyIntro       = 'The wizard is ready. When you click Install, it will:'
  ReadyList        = "•  back up {0}\gui\adeuib.pl`r`n•  write adeuib\_rdwind.r (modified) and adeuib\_tv64.r (new) into that library`r`n•  copy the source code, license and README to C:\Program Files\TreeViewAB64`r`n•  register the program in Settings > Apps, for uninstalling"
  Important        = 'Important'
  ImportantList    = "•  Compatible only with Progress OpenEdge __OEVER__ (64-bit).`r`n•  After installing a new Progress version or update (service pack), TreeView may stop working. In that case, uninstall and install it again.`r`n•  To undo: Settings > Apps > Installed apps > {0} > Uninstall."

  DoneTitle        = 'Setup complete'
  DoneText         = "{0} was installed in Progress OpenEdge at:`r`n{1}`r`n`r`nOpen a .p or .i file in the 64-bit AppBuilder: instead of the gray box you get a tree with Procedure Settings, Definitions, Main Block, Procedures and Functions. Double-click an item to open it in the Section Editor; the Filter field searches by name.`r`n`r`nTo undo, use Settings > Apps > Installed apps > {0} > Uninstall."

  RemoveTitle      = 'Uninstall TreeView'
  RemoveText       = "The wizard will remove {0} from Progress OpenEdge at:`r`n{1}`r`n`r`n•  restores the original adeuib\_rdwind.r into gui\adeuib.pl`r`n•  removes adeuib\_tv64.r from the library`r`n•  deletes the backup copy and the program folder`r`n`r`nClose the AppBuilder and all Progress sessions before continuing.`r`n`r`nClick Uninstall to continue."
  RemoveNoFolder   = '(Progress folder not recorded)'

  RemovedTitle     = 'Uninstall complete'
  RemovedText      = "{0} was removed.`r`n`r`nThe Progress gui\adeuib.pl file is back to the original, and the backup copy and setup files were deleted.`r`n`r`nThe 64-bit AppBuilder shows the standard window again when opening .p and .i files. You can install it again at any time."
}
