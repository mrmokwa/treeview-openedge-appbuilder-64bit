// Custom actions do MSI (JScript, imediatas). PS1 (acima) e o setup.ps1 ja montado.
// Retorno: 1 = ok, 2 = cancelado pelo usuario (sem erro 1722), 3 = falha.
function run(modo) {
  var sh = new ActiveXObject("WScript.Shell");
  var fso = new ActiveXObject("Scripting.FileSystemObject");
  var tmp = fso.GetSpecialFolder(2).Path + "\\TreeViewAB64-" + modo + ".ps1";
  var t = fso.CreateTextFile(tmp, true, true); t.Write(PS1); t.Close();
  var win = fso.GetSpecialFolder(0).Path;
  // O host de script do MSI e 32-bit: Sysnative abre o PowerShell 64-bit (registro 64-bit do Progress).
  var ps = win + "\\Sysnative\\WindowsPowerShell\\v1.0\\powershell.exe";
  if (!fso.FileExists(ps)) ps = win + "\\System32\\WindowsPowerShell\\v1.0\\powershell.exe";
  var sil = (parseInt(Session.Property("UILevel"), 10) <= 2) ? 1 : 0;
  var cmd = '"' + ps + '" -NoProfile -ExecutionPolicy Bypass -File "' + tmp + '" -Modo ' + modo + ' -Silencioso ' + sil;
  var dlc = Session.Property("PROGRESSDIR");
  if (dlc) cmd += ' -Dlc "' + dlc + '"';
  var rc = sh.Run(cmd, 0, true);
  try { fso.DeleteFile(tmp, true); } catch (e) {}
  return rc;
}
function Instalar() { var rc = run("instalar"); return rc == 0 ? 1 : (rc == 1 ? 2 : 3); }
function Remover()  { var rc = run("remover");  return rc == 0 ? 1 : (rc == 1 ? 2 : 3); }
function Concluido() { run("concluido"); return 1; }
function Removido()  { run("removido");  return 1; }
