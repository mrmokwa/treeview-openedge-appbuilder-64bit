param([string]$Modo = 'instalar', [string]$Dlc = '', [int]$Silencioso = 0)
# TreeView para AppBuilder 64-bit - telas do instalador (chamado pelo MSI).
#   -Modo instalar  : assistente (boas-vindas, licenca, pasta, pronto). 0 = segue, 1 = cancelado
#   -Modo concluido : tela final da instalacao
#   -Modo remover   : confirmacao da desinstalacao. 0 = segue, 1 = cancelado
#   -Modo removido  : tela final da desinstalacao
$ErrorActionPreference = 'SilentlyContinue'
$Produto = 'TreeView para AppBuilder 64-bit'
$Versao  = '__PRODVER__'
$PastaCfg = Join-Path $env:ProgramData 'TreeViewAB64'
$ArqDlc   = Join-Path $PastaCfg 'dlc.txt'

function Test-Dlc($d) { return ($d -and (Test-Path -LiteralPath (Join-Path $d 'gui\adeuib.pl'))) }
function Get-Versao($d) { return ((Get-Content -LiteralPath (Join-Path $d 'version')) -join ' ').Trim() }
function Test-Prowin { return [bool](Get-Process prowin, prowin32, prowin64) }

# ---------- pasta sugerida ----------
$sug = $null; $origem = ''
if (Test-Dlc $Dlc) { $sug = $Dlc.TrimEnd('\'); $origem = 'informada na linha de comando (PROGRESSDIR)' }
if (-not $sug) {
  $k = Get-ItemProperty 'HKLM:\SOFTWARE\PSC\PROGRESS\__OEVER__\Startup' -Name DLC
  if (Test-Dlc $k.DLC) { $sug = $k.DLC.TrimEnd('\'); $origem = 'encontrada no registro do Windows' } }
if (-not $sug -and (Test-Dlc $env:DLC)) { $sug = $env:DLC.TrimEnd('\'); $origem = 'encontrada na variável de ambiente DLC' }
if (-not $sug) { foreach ($c in 'C:\DLC__OEVER_NODOT__', 'D:\DLC__OEVER_NODOT__', 'C:\Progress\OpenEdge', 'C:\OpenEdge') {
  if (Test-Dlc $c) { $sug = $c; $origem = 'encontrada em uma pasta padrão'; break } } }

function Save-Dlc($d) {
  New-Item -ItemType Directory -Path $PastaCfg -Force | Out-Null
  Set-Content -LiteralPath $ArqDlc -Value $d -Encoding Default
}

# ---------- modo silencioso (msiexec /qn) ----------
if ($Silencioso -eq 1) {
  if ($Modo -eq 'instalar') {
    if (-not (Test-Dlc $sug)) { exit 3 }
    if ((Get-Versao $sug) -notmatch '__OEVER_RX__') { exit 3 }
    if (Test-Prowin) { exit 3 }
    Save-Dlc $sug; exit 0 }
  if ($Modo -eq 'remover' -and (Test-Prowin)) { exit 3 }
  exit 0
}

# ---------- interface ----------
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -Name Dpi -Namespace TV -MemberDefinition '[DllImport("user32.dll")] public static extern bool SetProcessDPIAware(); [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c); [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);'
[void][TV.Dpi]::SetProcessDPIAware()
[System.Windows.Forms.Application]::EnableVisualStyles()
# O instalador inicia o PowerShell oculto (SW_HIDE). O Windows aplica esse estado
# na primeira janela mostrada; uma janela descartavel consome isso.
$dummy = New-Object Windows.Forms.Form
$dummy.ShowInTaskbar = $false; $dummy.Opacity = 0; $dummy.FormBorderStyle = 'None'; $dummy.Size = New-Object Drawing.Size(1, 1)
$dummy.Show(); $dummy.Hide(); $dummy.Dispose()

function From-B64($s) { return New-Object IO.MemoryStream(, [Convert]::FromBase64String($s)) }
$imgIcone = [Drawing.Image]::FromStream((From-B64 '__PNG64__'))
$imgIcone48 = [Drawing.Image]::FromStream((From-B64 '__PNG48__'))
$icoForm = New-Object Drawing.Icon((From-B64 '__ICO__'))

$fBase   = New-Object Drawing.Font('Segoe UI', 9)
$fNegr   = New-Object Drawing.Font('Segoe UI Semibold', 9)
$fTitHdr = New-Object Drawing.Font('Segoe UI Semibold', 10.5)
$fTitBan = New-Object Drawing.Font('Segoe UI Light', 17)
$fPeq    = New-Object Drawing.Font('Segoe UI', 8)
$corAzul = [Drawing.Color]::FromArgb(24, 92, 170)
$corCinzaTxt = [Drawing.Color]::FromArgb(96, 96, 96)

$W = 620; $H = 450; $HRod = 52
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
# garantia extra: se a janela ainda estiver oculta, mostra
$tmVis = New-Object Windows.Forms.Timer; $tmVis.Interval = 400
$tmVis.Add_Tick({ $tmVis.Stop(); [void][TV.Dpi]::ShowWindow($f.Handle, 5); [void][TV.Dpi]::SetForegroundWindow($f.Handle); $f.Activate() })
$f.Add_Load({ $tmVis.Start() })

function New-Lbl($pai, $txt, $x, $y, $w, $h, $fonte = $null, $cor = $null) {
  $l = New-Object Windows.Forms.Label
  $l.Location = New-Object Drawing.Point($x, $y); $l.Size = New-Object Drawing.Size($w, $h)
  $l.Text = $txt; $l.BackColor = 'Transparent'
  if ($fonte) { $l.Font = $fonte }; if ($cor) { $l.ForeColor = $cor }
  $pai.Controls.Add($l); return $l
}
function New-Btn($pai, $txt, $x, $y) {
  $b = New-Object Windows.Forms.Button
  $b.Location = New-Object Drawing.Point($x, $y); $b.Size = New-Object Drawing.Size(92, 28)
  $b.Text = $txt; $b.FlatStyle = 'System'; $b.UseVisualStyleBackColor = $true
  $pai.Controls.Add($b); return $b
}
function New-Sep($pai, $y) {
  $s = New-Object Windows.Forms.Label
  $s.Location = New-Object Drawing.Point(0, $y); $s.Size = New-Object Drawing.Size($W, 2)
  $s.BorderStyle = 'Fixed3D'; $pai.Controls.Add($s); return $s
}

# rodape
$rod = New-Object Windows.Forms.Panel
$rod.Location = New-Object Drawing.Point(0, ($H - $HRod)); $rod.Size = New-Object Drawing.Size($W, $HRod)
$rod.BackColor = [Drawing.Color]::FromArgb(240, 240, 240)
$f.Controls.Add($rod)
New-Sep $rod 0 | Out-Null
New-Lbl $rod "$Produto  ·  versão $Versao" 14 18 260 18 $fPeq $corCinzaTxt | Out-Null
$bCancelar = New-Btn $rod 'Cancelar' ($W - 16 - 92) 12
$bAvancar  = New-Btn $rod 'Avançar >' ($W - 16 - 92 - 10 - 92) 12
$bVoltar   = New-Btn $rod '< Voltar' ($W - 16 - 92 - 10 - 92 - 92) 12

# cabecalho (paginas internas)
$cab = New-Object Windows.Forms.Panel
$cab.Location = New-Object Drawing.Point(0, 0); $cab.Size = New-Object Drawing.Size($W, 64)
$cab.BackColor = 'White'
$f.Controls.Add($cab)
$cabTit = New-Lbl $cab '' 22 12 500 22 $fTitHdr
$cabSub = New-Lbl $cab '' 36 34 480 20 $fBase $corCinzaTxt
$pic = New-Object Windows.Forms.PictureBox
$pic.Image = $imgIcone48; $pic.SizeMode = 'Zoom'
$pic.Location = New-Object Drawing.Point(($W - 16 - 44), 10); $pic.Size = New-Object Drawing.Size(44, 44)
$cab.Controls.Add($pic)
New-Sep $cab 62 | Out-Null

$AreaY = 64; $AreaH = $H - $HRod - 64
function New-Pagina { $p = New-Object Windows.Forms.Panel
  $p.Location = New-Object Drawing.Point(0, $AreaY); $p.Size = New-Object Drawing.Size($W, $AreaH)
  $p.BackColor = 'White'; $p.Visible = $false; $f.Controls.Add($p); return $p }

# pagina com faixa lateral (boas-vindas / conclusao)
function New-PaginaBanner($titulo, $texto) {
  $p = New-Object Windows.Forms.Panel
  $p.Location = New-Object Drawing.Point(0, 0); $p.Size = New-Object Drawing.Size($W, ($H - $HRod))
  $p.BackColor = 'White'; $p.Visible = $false; $f.Controls.Add($p)
  $ban = New-Object Windows.Forms.Panel
  $ban.Location = New-Object Drawing.Point(0, 0); $ban.Size = New-Object Drawing.Size(178, ($H - $HRod))
  $ban.Add_Paint({ param($s, $e)
    $r = $s.ClientRectangle
    $br = New-Object Drawing.Drawing2D.LinearGradientBrush($r, [Drawing.Color]::FromArgb(14, 52, 104), [Drawing.Color]::FromArgb(36, 118, 200), [single]90)
    $e.Graphics.FillRectangle($br, $r); $br.Dispose() })
  $p.Controls.Add($ban)
  $pb = New-Object Windows.Forms.PictureBox
  $pb.Image = $imgIcone; $pb.SizeMode = 'Zoom'; $pb.BackColor = 'Transparent'
  $pb.Location = New-Object Drawing.Point(24, 28); $pb.Size = New-Object Drawing.Size(64, 64)
  $ban.Controls.Add($pb)
  New-Lbl $ban "TreeView`r`npara AppBuilder`r`n64-bit" 24 104 140 64 (New-Object Drawing.Font('Segoe UI Semibold', 11)) ([Drawing.Color]::White) | Out-Null
  New-Lbl $ban "Para Progress OpenEdge __OEVER__" 24 ($H - $HRod - 40) 150 18 $fPeq ([Drawing.Color]::FromArgb(200, 220, 245)) | Out-Null
  New-Lbl $p $titulo 202 26 396 70 $fTitBan $corAzul | Out-Null
  $t = New-Lbl $p $texto 204 104 394 270 $fBase
  return $p
}

# ---------- textos ----------
$txtLicenca = @"
TERMOS DE LICENÇA - $Produto

Licença de uso gratuito para todos

1. Uso gratuito. Este software é gratuito para qualquer pessoa ou empresa. Você pode instalar, usar, copiar e distribuir, para fins pessoais ou comerciais, sem pagar nada e sem pedir autorização.

2. Modificações. O código-fonte acompanha o produto (pasta src na pasta de instalação). Você pode modificá-lo e distribuir versões modificadas, desde que mantenha estes termos e os avisos de licença.

3. Código de terceiros. O programa adeuib/_rdwind.p e os includes do AppBuilder usados na compilação são derivados do código-fonte do AppBuilder publicado pela Progress Software Corporation em github.com/progress/ADE, sob a Licença Apache, versão 2.0. Esses arquivos continuam sob aquela licença, cuja cópia está em LICENSE-Apache-2.0.txt na pasta de instalação. O arquivo _rdwind.p foi modificado para abrir a árvore de procedimentos no AppBuilder 64-bit.

4. Marcas. Progress, OpenEdge e AppBuilder são marcas da Progress Software Corporation. Este software não é um produto da Progress Software Corporation, nem é endossado ou suportado por ela.

5. Alteração na instalação do Progress. A instalação grava os arquivos adeuib\_rdwind.r (alterado) e adeuib\_tv64.r (novo) dentro de <pasta do Progress>\gui\adeuib.pl, depois de guardar uma cópia de segurança. A desinstalação devolve o arquivo original.

6. Compatibilidade. Compatível somente com o Progress OpenEdge __OEVER__ (64-bit). Depois de instalar uma nova versão ou atualização (service pack) do Progress, o recurso pode parar de funcionar; nesse caso, desinstale e instale novamente.

7. Sem garantia. O SOFTWARE É FORNECIDO "NO ESTADO EM QUE SE ENCONTRA", SEM GARANTIA DE QUALQUER TIPO, EXPRESSA OU IMPLÍCITA. EM NENHUMA HIPÓTESE OS AUTORES SERÃO RESPONSÁVEIS POR QUALQUER DANO OU PREJUÍZO DECORRENTE DO USO OU DA IMPOSSIBILIDADE DE USO DESTE SOFTWARE.
"@

$cfgDlc = ''
if (Test-Path -LiteralPath $ArqDlc) { $cfgDlc = (Get-Content -LiteralPath $ArqDlc | Select-Object -First 1).Trim() }

# ======================================================================
#  Telas finais e desinstalacao (pagina unica)
# ======================================================================
if ($Modo -ne 'instalar') {
  $bVoltar.Visible = $false; $cab.Visible = $false
  switch ($Modo) {
    'concluido' {
      $p = New-PaginaBanner 'Instalação concluída' ("O $Produto foi instalado no Progress OpenEdge em:`r`n$cfgDlc`r`n`r`n" +
        "Abra um arquivo .p ou .i no AppBuilder 64-bit: no lugar da caixa cinza aparece a árvore com Procedure Settings, Definitions, Main Block, Procedures e Functions. Duplo clique em um item abre o Section Editor, e o campo Filtro procura pelo nome.`r`n`r`n" +
        "Para desfazer, use Configurações > Aplicativos > Aplicativos instalados > $Produto > Desinstalar.")
      $bAvancar.Visible = $false; $bCancelar.Text = 'Concluir'; $f.AcceptButton = $bCancelar }
    'removido' {
      $p = New-PaginaBanner 'Desinstalação concluída' ("O $Produto foi removido.`r`n`r`n" +
        "O arquivo gui\adeuib.pl do Progress voltou ao original, e a cópia de segurança e os arquivos do instalador foram apagados.`r`n`r`n" +
        "O AppBuilder 64-bit volta a mostrar a janela padrão ao abrir arquivos .p e .i. Você pode instalar de novo quando quiser.")
      $bAvancar.Visible = $false; $bCancelar.Text = 'Concluir'; $f.AcceptButton = $bCancelar }
    'remover' {
      $onde = $cfgDlc; if (-not $onde) { $onde = '(pasta do Progress não registrada)' }
      $p = New-PaginaBanner "Desinstalar o TreeView" ("O assistente vai remover o $Produto do Progress OpenEdge em:`r`n$onde`r`n`r`n" +
        "•  devolve o adeuib\_rdwind.r original para gui\adeuib.pl`r`n" +
        "•  retira o adeuib\_tv64.r da biblioteca`r`n" +
        "•  apaga a cópia de segurança e a pasta do programa`r`n`r`n" +
        "Feche o AppBuilder e todas as sessões do Progress antes de continuar.`r`n`r`nClique em Desinstalar para continuar.")
      $bAvancar.Text = 'Desinstalar'; $f.AcceptButton = $bAvancar; $f.CancelButton = $bCancelar
      $script:rc = 1
      $bAvancar.Add_Click({
        while (Test-Prowin) {
          $r = [Windows.Forms.MessageBox]::Show($f, "O AppBuilder (prowin) está aberto.`r`nFeche todas as sessões do Progress e clique em Repetir.", $Produto, 'RetryCancel', 'Warning')
          if ($r -ne 'Retry') { return } }
        $script:rc = 0; $f.Close() })
      $bCancelar.Add_Click({ $f.Close() })
    }
  }
  $f.Text = $Produto
  if ($Modo -ne 'remover') { $bCancelar.Add_Click({ $f.Close() }) }
  $p.Visible = $true
  [void]$f.ShowDialog()
  if ($Modo -eq 'remover') { exit $script:rc }
  exit 0
}

# ======================================================================
#  Assistente de instalacao
# ======================================================================
$f.Text = "Instalação do $Produto"

# 0 - boas-vindas
$p0 = New-PaginaBanner "Bem-vindo ao assistente de instalação do TreeView" ("Este assistente instala o $Produto.`r`n`r`n" +
  "No AppBuilder 64-bit, os arquivos .p e .i abrem com uma caixa cinza vazia. O TreeView troca essa caixa por uma árvore com Procedure Settings, Definitions, Main Block, Procedures e Functions, como no AppBuilder 32-bit.`r`n`r`n" +
  "Feche o AppBuilder e as sessões do Progress antes de instalar.`r`n`r`nClique em Avançar para continuar ou em Cancelar para sair.")

# 1 - licenca
$p1 = New-Pagina
New-Lbl $p1 'Leia os termos de licença a seguir. É preciso aceitá-los para instalar.' 22 14 576 20 | Out-Null
$rt = New-Object Windows.Forms.RichTextBox
$rt.Location = New-Object Drawing.Point(22, 38); $rt.Size = New-Object Drawing.Size(576, 220)
$rt.ReadOnly = $true; $rt.BackColor = 'White'; $rt.BorderStyle = 'FixedSingle'; $rt.ScrollBars = 'Vertical'
$rt.Font = $fBase; $rt.Text = $txtLicenca; $rt.DetectUrls = $false
$p1.Controls.Add($rt)
$rt.SelectionStart = 0; $rt.SelectionLength = $txtLicenca.IndexOf("`n"); $rt.SelectionFont = $fNegr; $rt.SelectionLength = 0
$ck = New-Object Windows.Forms.CheckBox
$ck.Location = New-Object Drawing.Point(24, 270); $ck.Size = New-Object Drawing.Size(400, 22)
$ck.Text = 'Aceito os termos de licença'; $ck.BackColor = 'Transparent'
$p1.Controls.Add($ck)

# 2 - pasta do Progress
$p2 = New-Pagina
New-Lbl $p2 'O TreeView é gravado dentro da biblioteca do AppBuilder (gui\adeuib.pl) da instalação do Progress OpenEdge __OEVER__ 64-bit. Confira a pasta sugerida ou escolha outra.' 22 16 576 40 | Out-Null
New-Lbl $p2 'Pasta de instalação do Progress OpenEdge __OEVER__:' 22 74 400 18 $fNegr | Out-Null
$tb = New-Object Windows.Forms.TextBox
$tb.Location = New-Object Drawing.Point(22, 96); $tb.Size = New-Object Drawing.Size(474, 24)
$p2.Controls.Add($tb)
$bProc = New-Object Windows.Forms.Button
$bProc.Location = New-Object Drawing.Point(506, 94); $bProc.Size = New-Object Drawing.Size(92, 27)
$bProc.Text = 'Procurar...'; $bProc.FlatStyle = 'System'
$p2.Controls.Add($bProc)
$stIco = New-Lbl $p2 '' 22 132 22 22 (New-Object Drawing.Font('Segoe UI Symbol', 11))
$stTxt = New-Lbl $p2 '' 46 134 552 40
$stOri = New-Lbl $p2 '' 46 172 552 20 $fBase $corCinzaTxt
$script:dlcOk = $false
function Validar-Pasta {
  $d = $tb.Text.Trim().TrimEnd('\')
  $script:dlcOk = $false
  if (-not (Test-Dlc $d)) {
    $stIco.Text = [string][char]0x2716; $stIco.ForeColor = 'Firebrick'
    $stTxt.ForeColor = 'Firebrick'; $stTxt.Text = 'Não há gui\adeuib.pl nesta pasta. Escolha a pasta onde o OpenEdge foi instalado (por exemplo C:\DLC__OEVER_NODOT__).'
  } else {
    $v = Get-Versao $d
    if ($v -notmatch '__OEVER_RX__') {
      $stIco.Text = [string][char]0x2716; $stIco.ForeColor = 'Firebrick'
      $stTxt.ForeColor = 'Firebrick'; $stTxt.Text = "Versão não suportada: $v`r`nO TreeView é compatível somente com o OpenEdge __OEVER__."
    } else {
      $stIco.Text = [string][char]0x2714; $stIco.ForeColor = 'ForestGreen'
      $stTxt.ForeColor = 'ForestGreen'; $stTxt.Text = "Progress OpenEdge encontrado: $v"
      $script:dlcOk = $true } }
  if ($script:pagina -eq 2) { $bAvancar.Enabled = $script:dlcOk }
}
$tb.Add_TextChanged({ Validar-Pasta })
$bProc.Add_Click({
  $fb = New-Object Windows.Forms.FolderBrowserDialog
  $fb.Description = 'Escolha a pasta de instalação do Progress OpenEdge __OEVER__ (a pasta que contém gui\adeuib.pl).'
  $fb.ShowNewFolderButton = $false
  if (Test-Path -LiteralPath $tb.Text) { $fb.SelectedPath = $tb.Text }
  if ($fb.ShowDialog($f) -eq 'OK') { $tb.Text = $fb.SelectedPath } })
if ($sug) { $tb.Text = $sug; $stOri.Text = "Pasta $origem." }
else { $tb.Text = 'C:\DLC__OEVER_NODOT__'; $stOri.Text = 'Não encontrei o OpenEdge __OEVER__ automaticamente. Informe a pasta.' }

# 3 - pronto para instalar
$p3 = New-Pagina
New-Lbl $p3 'O assistente está pronto. Ao clicar em Instalar, ele vai:' 22 16 576 20 | Out-Null
$resumo = New-Lbl $p3 '' 34 42 564 96
$av = New-Object Windows.Forms.Panel
$av.Location = New-Object Drawing.Point(22, 150); $av.Size = New-Object Drawing.Size(576, 150)
$av.BackColor = [Drawing.Color]::FromArgb(255, 248, 225)
$av.Add_Paint({ param($s, $e) $e.Graphics.DrawRectangle((New-Object Drawing.Pen([Drawing.Color]::FromArgb(240, 200, 100))), 0, 0, $s.Width - 1, $s.Height - 1) })
$p3.Controls.Add($av)
New-Lbl $av ([string][char]0x26A0 + '  Importante') 12 10 300 20 $fNegr ([Drawing.Color]::FromArgb(140, 90, 0)) | Out-Null
New-Lbl $av ("•  Compatível somente com o Progress OpenEdge __OEVER__ (64-bit).`r`n" +
  "•  Depois de instalar uma nova versão ou atualização (service pack) do Progress, o TreeView pode parar de funcionar. Nesse caso, desinstale e instale de novo.`r`n" +
  "•  Para desfazer: Configurações > Aplicativos > Aplicativos instalados > $Produto > Desinstalar.") 12 34 552 110 | Out-Null

# ---------- navegacao ----------
$paginas = @($p0, $p1, $p2, $p3)
$cabTxt = @(@('', ''),
  @('Termos de licença', 'Licença de uso gratuito para todos.'),
  @('Pasta do Progress OpenEdge', 'Onde o Progress OpenEdge __OEVER__ 64-bit está instalado?'),
  @('Pronto para instalar', 'Confira as informações antes de instalar.'))
$script:pagina = 0
function Mostrar($n) {
  $script:pagina = $n
  for ($i = 0; $i -lt $paginas.Count; $i++) { $paginas[$i].Visible = ($i -eq $n) }
  $cab.Visible = ($n -gt 0)
  $cabTit.Text = $cabTxt[$n][0]; $cabSub.Text = $cabTxt[$n][1]
  $bVoltar.Enabled = ($n -gt 0)
  $bAvancar.Text = $(if ($n -eq 3) { 'Instalar' } else { 'Avançar >' })
  switch ($n) {
    0 { $bAvancar.Enabled = $true }
    1 { $bAvancar.Enabled = $ck.Checked }
    2 { Validar-Pasta }
    3 { $bAvancar.Enabled = $true
        $d = $tb.Text.Trim().TrimEnd('\')
        $resumo.Text = "•  guardar uma cópia de segurança de $d\gui\adeuib.pl`r`n" +
          "•  gravar adeuib\_rdwind.r (alterado) e adeuib\_tv64.r (novo) dentro dessa biblioteca`r`n" +
          "•  copiar o código-fonte, a licença e o LEIAME para C:\Program Files\TreeViewAB64`r`n" +
          "•  registrar o programa em Configurações > Aplicativos, para desinstalar" }
  }
  if ($bAvancar.Enabled) { $bAvancar.Focus() | Out-Null }
}
$ck.Add_CheckedChanged({ if ($script:pagina -eq 1) { $bAvancar.Enabled = $ck.Checked } })
$bVoltar.Add_Click({ if ($script:pagina -gt 0) { Mostrar ($script:pagina - 1) } })
$script:rc = 1
$bAvancar.Add_Click({
  if ($script:pagina -lt 3) { Mostrar ($script:pagina + 1); return }
  while (Test-Prowin) {
    $r = [Windows.Forms.MessageBox]::Show($f, "O AppBuilder (prowin) está aberto.`r`nFeche todas as sessões do Progress e clique em Repetir.", $Produto, 'RetryCancel', 'Warning')
    if ($r -ne 'Retry') { return } }
  Save-Dlc ($tb.Text.Trim().TrimEnd('\'))
  $script:rc = 0; $script:saindo = $true; $f.Close() })
$bCancelar.Add_Click({ $f.Close() })
$f.Add_FormClosing({ param($s, $e)
  if ($script:saindo) { return }
  $r = [Windows.Forms.MessageBox]::Show($f, 'Deseja cancelar a instalação do TreeView?', $Produto, 'YesNo', 'Question')
  if ($r -ne 'Yes') { $e.Cancel = $true } else { $script:saindo = $true } })
$f.AcceptButton = $bAvancar
Mostrar 0
[void]$f.ShowDialog()
exit $script:rc
