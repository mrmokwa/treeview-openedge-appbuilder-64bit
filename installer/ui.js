// MSI custom actions (JScript, immediate). PS1 (prepended by build.py) is the
// assembled ps/setup.ps1 with the language tables.
// Return value: 1 = ok, 2 = cancelled by the user (clean exit, no error 1722), 3 = failure.
function run(mode) {
  var sh = new ActiveXObject("WScript.Shell");
  var fso = new ActiveXObject("Scripting.FileSystemObject");
  var tmp = fso.GetSpecialFolder(2).Path + "\\TreeViewAB64-" + mode + ".ps1";
  var t = fso.CreateTextFile(tmp, true, true); t.Write(PS1); t.Close();
  var win = fso.GetSpecialFolder(0).Path;
  // The MSI script host is 32-bit: Sysnative starts the 64-bit PowerShell,
  // which sees the 64-bit Progress registry keys.
  var ps = win + "\\Sysnative\\WindowsPowerShell\\v1.0\\powershell.exe";
  if (!fso.FileExists(ps)) ps = win + "\\System32\\WindowsPowerShell\\v1.0\\powershell.exe";
  var silent = (parseInt(Session.Property("UILevel"), 10) <= 2) ? 1 : 0;
  var cmd = '"' + ps + '" -NoProfile -ExecutionPolicy Bypass -File "' + tmp + '" -Mode ' + mode + ' -Silent ' + silent;
  var dlc = Session.Property("PROGRESSDIR");
  if (dlc) cmd += ' -Dlc "' + dlc + '"';
  var rc = sh.Run(cmd, 0, true);
  try { fso.DeleteFile(tmp, true); } catch (e) {}
  return rc;
}
function Install() {
  var rc = run("install");
  if (rc != 0) return rc == 1 ? 2 : 3;
  // Pass the chosen folder to the deferred action (treeview.cmd install "<DLC>").
  // An older version removed during an upgrade may delete dlc.txt, so the
  // folder must not depend on that file.
  try {
    var fso = new ActiveXObject("Scripting.FileSystemObject");
    var sh = new ActiveXObject("WScript.Shell");
    var cfg = sh.ExpandEnvironmentStrings("%ProgramData%") + "\\TreeViewAB64\\dlc.txt";
    var f = fso.OpenTextFile(cfg, 1);
    var d = f.ReadLine(); f.Close();
    if (d) Session.Property("PROGRESSDIR") = d.replace(/^\s+|\s+$/g, "");
  } catch (e) { return 3; }
  return 1;
}
function Remove()    { var rc = run("remove");  return rc == 0 ? 1 : (rc == 1 ? 2 : 3); }
function Installed() { run("installed"); return 1; }
function Removed()   { run("removed");  return 1; }
