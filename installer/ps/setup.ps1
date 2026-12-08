param([string]$Mode = 'install', [string]$Dlc = '', [int]$Silent = 0)
# TreeView for AppBuilder 64-bit - installer screens (run by the MSI, see telas.js).
#   -Mode install   : wizard (welcome, license, folder, ready). exit 0 = go on, 1 = cancelled
#   -Mode installed : final screen after installing
#   -Mode remove    : uninstall confirmation. exit 0 = go on, 1 = cancelled
#   -Mode removed   : final screen after uninstalling
# Texts come from installer/lang/*.psd1 (embedded by build.py): the Windows UI
# language picks the file, English is the fallback.
$ErrorActionPreference = 'SilentlyContinue'
$ProdVer = '__PRODVER__'
$CfgDir  = Join-Path $env:ProgramData 'TreeViewAB64'
$DlcFile = Join-Path $CfgDir 'dlc.txt'

# ---------- language ----------
$AllTexts = @{
# __LANG_TABLES__
}
$AllLicenses = @{
# __LICENSE_TABLES__
}
$lang = (Get-UICulture).TwoLetterISOLanguageName
if (-not $AllTexts.ContainsKey($lang)) { $lang = 'en' }
$T = $AllTexts[$lang]
foreach ($k in $AllTexts['en'].Keys) { if (-not $T.ContainsKey($k)) { $T[$k] = $AllTexts['en'][$k] } }
$LicenseText = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($AllLicenses[$lang]))
$Product = $T.Product

function Test-Dlc($d) { return ($d -and (Test-Path -LiteralPath (Join-Path $d 'gui\adeuib.pl'))) }
function Get-OEVersion($d) { return ((Get-Content -LiteralPath (Join-Path $d 'version')) -join ' ').Trim() }
function Test-Prowin { return [bool](Get-Process prowin, prowin32, prowin64) }

# ---------- suggested folder ----------
$sug = $null; $origin = ''
if (Test-Dlc $Dlc) { $sug = $Dlc.TrimEnd('\'); $origin = $T.OriginCmdLine }
if (-not $sug) {
  $k = Get-ItemProperty 'HKLM:\SOFTWARE\PSC\PROGRESS\__OEVER__\Startup' -Name DLC
  if (Test-Dlc $k.DLC) { $sug = $k.DLC.TrimEnd('\'); $origin = $T.OriginRegistry } }
if (-not $sug -and (Test-Dlc $env:DLC)) { $sug = $env:DLC.TrimEnd('\'); $origin = $T.OriginEnv }
if (-not $sug) { foreach ($c in 'C:\DLC__OEVER_NODOT__', 'D:\DLC__OEVER_NODOT__', 'C:\Progress\OpenEdge', 'C:\OpenEdge') {
  if (Test-Dlc $c) { $sug = $c; $origin = $T.OriginDefault; break } } }

function Save-Dlc($d) {
  New-Item -ItemType Directory -Path $CfgDir -Force | Out-Null
  Set-Content -LiteralPath $DlcFile -Value $d -Encoding Default
}

# ---------- silent mode (msiexec /qn) ----------
if ($Silent -eq 1) {
  if ($Mode -eq 'install') {
    if (-not (Test-Dlc $sug)) { exit 3 }
    if ((Get-OEVersion $sug) -notmatch '__OEVER_RX__') { exit 3 }
    if (Test-Prowin) { exit 3 }
    Save-Dlc $sug; exit 0 }
  if ($Mode -eq 'remove' -and (Test-Prowin)) { exit 3 }
  exit 0
}

# ---------- UI ----------
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -Name Dpi -Namespace TV -MemberDefinition '[DllImport("user32.dll")] public static extern bool SetProcessDPIAware(); [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c); [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);'
[void][TV.Dpi]::SetProcessDPIAware()
[System.Windows.Forms.Application]::EnableVisualStyles()
# The MSI starts PowerShell hidden (SW_HIDE) and Windows applies that state to the
# first window the process shows. A throw-away window consumes it.
$dummy = New-Object Windows.Forms.Form
$dummy.ShowInTaskbar = $false; $dummy.Opacity = 0; $dummy.FormBorderStyle = 'None'; $dummy.Size = New-Object Drawing.Size(1, 1)
$dummy.Show(); $dummy.Hide(); $dummy.Dispose()

function From-B64($s) { return New-Object IO.MemoryStream(, [Convert]::FromBase64String($s)) }
$imgIcon   = [Drawing.Image]::FromStream((From-B64 '__PNG64__'))
$imgIcon48 = [Drawing.Image]::FromStream((From-B64 '__PNG48__'))
$icoForm   = New-Object Drawing.Icon((From-B64 '__ICO__'))

$fBase   = New-Object Drawing.Font('Segoe UI', 9)
$fBold   = New-Object Drawing.Font('Segoe UI Semibold', 9)
$fHdr    = New-Object Drawing.Font('Segoe UI Semibold', 10.5)
$fBanner = New-Object Drawing.Font('Segoe UI Light', 17)
$fSmall  = New-Object Drawing.Font('Segoe UI', 8)
$cBlue   = [Drawing.Color]::FromArgb(24, 92, 170)
$cGray   = [Drawing.Color]::FromArgb(96, 96, 96)

$W = 620; $H = 450; $HFoot = 52
$f = New-Object Windows.Forms.Form
$f.AutoScaleDimensions = New-Object Drawing.SizeF(96, 96)
$f.AutoScaleMode = 'Dpi'
$f.Font = $fBase
$f.ClientSize = New-Object Drawing.Size($W, $H)
$f.StartPosition = 'CenterScreen'
$f.FormBorderStyle = 'FixedDialog'
$f.MaximizeBox = $false; $f.MinimizeBox = $false
$f.ShowInTaskbar = $true
$f.TopMost = $true
$f.BackColor = 'White'
$f.Icon = $icoForm
$f.Add_Shown({ $f.Activate(); $f.TopMost = $false })
# extra safety: if the window is still hidden, show it
$tmShow = New-Object Windows.Forms.Timer; $tmShow.Interval = 400
$tmShow.Add_Tick({ $tmShow.Stop(); [void][TV.Dpi]::ShowWindow($f.Handle, 5); [void][TV.Dpi]::SetForegroundWindow($f.Handle); $f.Activate() })
$f.Add_Load({ $tmShow.Start() })

function New-Lbl($parent, $text, $x, $y, $w, $h, $font = $null, $color = $null) {
  $l = New-Object Windows.Forms.Label
  $l.Location = New-Object Drawing.Point($x, $y); $l.Size = New-Object Drawing.Size($w, $h)
  $l.Text = $text; $l.BackColor = 'Transparent'
  if ($font) { $l.Font = $font }; if ($color) { $l.ForeColor = $color }
  $parent.Controls.Add($l); return $l
}
function New-Btn($parent, $text, $x, $y) {
  $b = New-Object Windows.Forms.Button
  $b.Location = New-Object Drawing.Point($x, $y); $b.Size = New-Object Drawing.Size(92, 28)
  $b.Text = $text; $b.FlatStyle = 'System'; $b.UseVisualStyleBackColor = $true
  $parent.Controls.Add($b); return $b
}
function New-Sep($parent, $y) {
  $s = New-Object Windows.Forms.Label
  $s.Location = New-Object Drawing.Point(0, $y); $s.Size = New-Object Drawing.Size($W, 2)
  $s.BorderStyle = 'Fixed3D'; $parent.Controls.Add($s); return $s
}

# footer
$foot = New-Object Windows.Forms.Panel
$foot.Location = New-Object Drawing.Point(0, ($H - $HFoot)); $foot.Size = New-Object Drawing.Size($W, $HFoot)
$foot.BackColor = [Drawing.Color]::FromArgb(240, 240, 240)
$f.Controls.Add($foot)
New-Sep $foot 0 | Out-Null
New-Lbl $foot "$Product  ·  $($T.VersionLabel) $ProdVer" 14 18 280 18 $fSmall $cGray | Out-Null
$bCancel = New-Btn $foot $T.Cancel ($W - 16 - 92) 12
$bNext   = New-Btn $foot $T.Next ($W - 16 - 92 - 10 - 92) 12
$bBack   = New-Btn $foot $T.Back ($W - 16 - 92 - 10 - 92 - 92) 12

# header (inner pages)
$hdr = New-Object Windows.Forms.Panel
$hdr.Location = New-Object Drawing.Point(0, 0); $hdr.Size = New-Object Drawing.Size($W, 64)
$hdr.BackColor = 'White'
$f.Controls.Add($hdr)
$hdrTitle = New-Lbl $hdr '' 22 12 500 22 $fHdr
$hdrSub   = New-Lbl $hdr '' 36 34 480 20 $fBase $cGray
$pic = New-Object Windows.Forms.PictureBox
$pic.Image = $imgIcon48; $pic.SizeMode = 'Zoom'
$pic.Location = New-Object Drawing.Point(($W - 16 - 44), 10); $pic.Size = New-Object Drawing.Size(44, 44)
$hdr.Controls.Add($pic)
New-Sep $hdr 62 | Out-Null

$AreaY = 64; $AreaH = $H - $HFoot - 64
function New-Page { $p = New-Object Windows.Forms.Panel
  $p.Location = New-Object Drawing.Point(0, $AreaY); $p.Size = New-Object Drawing.Size($W, $AreaH)
  $p.BackColor = 'White'; $p.Visible = $false; $f.Controls.Add($p); return $p }

# page with a side banner (welcome / finish)
function New-BannerPage($title, $text) {
  $p = New-Object Windows.Forms.Panel
  $p.Location = New-Object Drawing.Point(0, 0); $p.Size = New-Object Drawing.Size($W, ($H - $HFoot))
  $p.BackColor = 'White'; $p.Visible = $false; $f.Controls.Add($p)
  $ban = New-Object Windows.Forms.Panel
  $ban.Location = New-Object Drawing.Point(0, 0); $ban.Size = New-Object Drawing.Size(178, ($H - $HFoot))
  $ban.Add_Paint({ param($s, $e)
    $r = $s.ClientRectangle
    $br = New-Object Drawing.Drawing2D.LinearGradientBrush($r, [Drawing.Color]::FromArgb(14, 52, 104), [Drawing.Color]::FromArgb(36, 118, 200), [single]90)
    $e.Graphics.FillRectangle($br, $r); $br.Dispose() })
  $p.Controls.Add($ban)
  $pb = New-Object Windows.Forms.PictureBox
  $pb.Image = $imgIcon; $pb.SizeMode = 'Zoom'; $pb.BackColor = 'Transparent'
  $pb.Location = New-Object Drawing.Point(24, 28); $pb.Size = New-Object Drawing.Size(64, 64)
  $ban.Controls.Add($pb)
  New-Lbl $ban $T.BannerName 24 104 140 64 (New-Object Drawing.Font('Segoe UI Semibold', 11)) ([Drawing.Color]::White) | Out-Null
  New-Lbl $ban $T.BannerFor 24 ($H - $HFoot - 40) 150 18 $fSmall ([Drawing.Color]::FromArgb(200, 220, 245)) | Out-Null
  New-Lbl $p $title 202 26 396 70 $fBanner $cBlue | Out-Null
  New-Lbl $p $text 204 104 394 270 $fBase | Out-Null
  return $p
}

$cfgDlc = ''
if (Test-Path -LiteralPath $DlcFile) { $cfgDlc = (Get-Content -LiteralPath $DlcFile | Select-Object -First 1).Trim() }

# ======================================================================
#  Final screens and uninstall (single page)
# ======================================================================
if ($Mode -ne 'install') {
  $bBack.Visible = $false; $hdr.Visible = $false
  switch ($Mode) {
    'installed' {
      $p = New-BannerPage $T.DoneTitle ($T.DoneText -f $Product, $cfgDlc)
      $bNext.Visible = $false; $bCancel.Text = $T.Finish; $f.AcceptButton = $bCancel }
    'removed' {
      $p = New-BannerPage $T.RemovedTitle ($T.RemovedText -f $Product)
      $bNext.Visible = $false; $bCancel.Text = $T.Finish; $f.AcceptButton = $bCancel }
    'remove' {
      $where = $cfgDlc; if (-not $where) { $where = $T.RemoveNoFolder }
      $p = New-BannerPage $T.RemoveTitle ($T.RemoveText -f $Product, $where)
      $bNext.Text = $T.Uninstall; $f.AcceptButton = $bNext; $f.CancelButton = $bCancel
      $script:rc = 1
      $bNext.Add_Click({
        while (Test-Prowin) {
          $r = [Windows.Forms.MessageBox]::Show($f, $T.ProwinOpen, $Product, 'RetryCancel', 'Warning')
          if ($r -ne 'Retry') { return } }
        $script:rc = 0; $f.Close() })
    }
  }
  $f.Text = $Product
  $bCancel.Add_Click({ $f.Close() })
  $p.Visible = $true
  [void]$f.ShowDialog()
  if ($Mode -eq 'remove') { exit $script:rc }
  exit 0
}

# ======================================================================
#  Setup wizard
# ======================================================================
$f.Text = $T.SetupTitle -f $Product

# 0 - welcome
$p0 = New-BannerPage $T.WelcomeTitle ($T.WelcomeText -f $Product)

# 1 - license
$p1 = New-Page
New-Lbl $p1 $T.LicenseIntro 22 14 576 20 | Out-Null
$rt = New-Object Windows.Forms.RichTextBox
$rt.Location = New-Object Drawing.Point(22, 38); $rt.Size = New-Object Drawing.Size(576, 220)
$rt.ReadOnly = $true; $rt.BackColor = 'White'; $rt.BorderStyle = 'FixedSingle'; $rt.ScrollBars = 'Vertical'
$rt.Font = $fBase; $rt.Text = $LicenseText; $rt.DetectUrls = $false
$p1.Controls.Add($rt)
$rt.SelectionStart = 0; $rt.SelectionLength = [Math]::Max(0, $LicenseText.IndexOf("`n")); $rt.SelectionFont = $fBold; $rt.SelectionLength = 0
$ck = New-Object Windows.Forms.CheckBox
$ck.Location = New-Object Drawing.Point(24, 270); $ck.Size = New-Object Drawing.Size(400, 22)
$ck.Text = $T.LicenseAccept; $ck.BackColor = 'Transparent'
$p1.Controls.Add($ck)

# 2 - Progress folder
$p2 = New-Page
New-Lbl $p2 $T.FolderIntro 22 16 576 40 | Out-Null
New-Lbl $p2 $T.FolderLabel 22 74 400 18 $fBold | Out-Null
$tb = New-Object Windows.Forms.TextBox
$tb.Location = New-Object Drawing.Point(22, 96); $tb.Size = New-Object Drawing.Size(474, 24)
$p2.Controls.Add($tb)
$bBrowse = New-Object Windows.Forms.Button
$bBrowse.Location = New-Object Drawing.Point(506, 94); $bBrowse.Size = New-Object Drawing.Size(92, 27)
$bBrowse.Text = $T.Browse; $bBrowse.FlatStyle = 'System'
$p2.Controls.Add($bBrowse)
$stIcon = New-Lbl $p2 '' 22 132 22 22 (New-Object Drawing.Font('Segoe UI Symbol', 11))
$stText = New-Lbl $p2 '' 46 134 552 40
$stOrig = New-Lbl $p2 '' 46 172 552 20 $fBase $cGray
$script:dlcOk = $false
function Test-Folder {
  $d = $tb.Text.Trim().TrimEnd('\')
  $script:dlcOk = $false
  if (-not (Test-Dlc $d)) {
    $stIcon.Text = [string][char]0x2716; $stIcon.ForeColor = 'Firebrick'
    $stText.ForeColor = 'Firebrick'; $stText.Text = $T.FolderNoLib
  } else {
    $v = Get-OEVersion $d
    if ($v -notmatch '__OEVER_RX__') {
      $stIcon.Text = [string][char]0x2716; $stIcon.ForeColor = 'Firebrick'
      $stText.ForeColor = 'Firebrick'; $stText.Text = $T.FolderBadVer -f $v
    } else {
      $stIcon.Text = [string][char]0x2714; $stIcon.ForeColor = 'ForestGreen'
      $stText.ForeColor = 'ForestGreen'; $stText.Text = $T.FolderOk -f $v
      $script:dlcOk = $true } }
  if ($script:page -eq 2) { $bNext.Enabled = $script:dlcOk }
}
$tb.Add_TextChanged({ Test-Folder })
$bBrowse.Add_Click({
  $fb = New-Object Windows.Forms.FolderBrowserDialog
  $fb.Description = $T.BrowseDesc
  $fb.ShowNewFolderButton = $false
  if (Test-Path -LiteralPath $tb.Text) { $fb.SelectedPath = $tb.Text }
  if ($fb.ShowDialog($f) -eq 'OK') { $tb.Text = $fb.SelectedPath } })
if ($sug) { $tb.Text = $sug; $stOrig.Text = $T.OriginShown -f $origin }
else { $tb.Text = 'C:\DLC__OEVER_NODOT__'; $stOrig.Text = $T.OriginNone }

# 3 - ready to install
$p3 = New-Page
New-Lbl $p3 $T.ReadyIntro 22 16 576 20 | Out-Null
$summary = New-Lbl $p3 '' 34 42 564 96
$warn = New-Object Windows.Forms.Panel
$warn.Location = New-Object Drawing.Point(22, 150); $warn.Size = New-Object Drawing.Size(576, 150)
$warn.BackColor = [Drawing.Color]::FromArgb(255, 248, 225)
$warn.Add_Paint({ param($s, $e) $e.Graphics.DrawRectangle((New-Object Drawing.Pen([Drawing.Color]::FromArgb(240, 200, 100))), 0, 0, $s.Width - 1, $s.Height - 1) })
$p3.Controls.Add($warn)
New-Lbl $warn ([string][char]0x26A0 + '  ' + $T.Important) 12 10 300 20 $fBold ([Drawing.Color]::FromArgb(140, 90, 0)) | Out-Null
New-Lbl $warn ($T.ImportantList -f $Product) 12 34 552 110 | Out-Null

# ---------- navigation ----------
$pages = @($p0, $p1, $p2, $p3)
$hdrTexts = @(@('', ''), @($T.LicenseHeader, $T.LicenseSub), @($T.FolderHeader, $T.FolderSub), @($T.ReadyHeader, $T.ReadySub))
$script:page = 0
function Show-Page($n) {
  $script:page = $n
  for ($i = 0; $i -lt $pages.Count; $i++) { $pages[$i].Visible = ($i -eq $n) }
  $hdr.Visible = ($n -gt 0)
  $hdrTitle.Text = $hdrTexts[$n][0]; $hdrSub.Text = $hdrTexts[$n][1]
  $bBack.Enabled = ($n -gt 0)
  $bNext.Text = $(if ($n -eq 3) { $T.Install } else { $T.Next })
  switch ($n) {
    0 { $bNext.Enabled = $true }
    1 { $bNext.Enabled = $ck.Checked }
    2 { Test-Folder }
    3 { $bNext.Enabled = $true
        $summary.Text = $T.ReadyList -f $tb.Text.Trim().TrimEnd('\') }
  }
  if ($bNext.Enabled) { $bNext.Focus() | Out-Null }
}
$ck.Add_CheckedChanged({ if ($script:page -eq 1) { $bNext.Enabled = $ck.Checked } })
$bBack.Add_Click({ if ($script:page -gt 0) { Show-Page ($script:page - 1) } })
$script:rc = 1
$bNext.Add_Click({
  if ($script:page -lt 3) { Show-Page ($script:page + 1); return }
  while (Test-Prowin) {
    $r = [Windows.Forms.MessageBox]::Show($f, $T.ProwinOpen, $Product, 'RetryCancel', 'Warning')
    if ($r -ne 'Retry') { return } }
  Save-Dlc ($tb.Text.Trim().TrimEnd('\'))
  $script:rc = 0; $script:leaving = $true; $f.Close() })
$bCancel.Add_Click({ $f.Close() })
$f.Add_FormClosing({ param($s, $e)
  if ($script:leaving) { return }
  $r = [Windows.Forms.MessageBox]::Show($f, $T.ConfirmCancel, $Product, 'YesNo', 'Question')
  if ($r -ne 'Yes') { $e.Cancel = $true } else { $script:leaving = $true } })
$f.AcceptButton = $bNext
Show-Page 0
[void]$f.ShowDialog()
exit $script:rc
