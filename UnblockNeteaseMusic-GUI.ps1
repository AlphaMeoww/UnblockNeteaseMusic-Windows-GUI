param([switch]$Background)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class UnmTaskbarIcon {
 [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr hWnd, int msg, IntPtr wParam, IntPtr lParam);
 [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
 [DllImport("shell32.dll", CharSet=CharSet.Unicode)] public static extern void SetCurrentProcessExplicitAppUserModelID(string appID);
}
'@
$Exe=Join-Path $PSScriptRoot 'unblockneteasemusic-win-x64.exe'
if(!(Test-Path $Exe)){$downloadExe=Join-Path $env:USERPROFILE 'Downloads\unblockneteasemusic-win-x64.exe';if(Test-Path $downloadExe){$Exe=$downloadExe}}
if(!(Test-Path $Exe)){$Exe=Join-Path $PSScriptRoot 'unblockneteasemusic-win-x64.exe'}
$DataDir=Join-Path $env:APPDATA 'UnblockNeteaseMusic'
$ConfigPath=Join-Path $DataDir 'config.json'; $PidPath=Join-Path $DataDir 'server.pid'; $LogPath=Join-Path $DataDir 'server.log'
$RunKey='HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'; $RunName='UnblockNeteaseMusicServer'
New-Item -ItemType Directory -Force -Path $DataDir | Out-Null
function Get-Config {
  $c=[ordered]@{Address='127.0.0.1';Port='8080';Upstream='';Sources='';Autostart=$true;EnableFlac=$true;MinBr='320000';SelectMaxBr=$true}
  if(Test-Path $ConfigPath){try{$saved=Get-Content -Raw $ConfigPath|ConvertFrom-Json;foreach($k in $c.Keys){if($null -ne $saved.$k){$c[$k]=$saved.$k}}}catch{}}
  return $c
}
function Set-Autostart([bool]$enabled){
  if($enabled){$pw=Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe';$cmd='"{0}" -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "{1}" -Background' -f $pw,$PSCommandPath;New-ItemProperty -Path $RunKey -Name $RunName -Value $cmd -PropertyType String -Force|Out-Null}
  else{Remove-ItemProperty -Path $RunKey -Name $RunName -ErrorAction SilentlyContinue}
}
function Quote-Arg([string]$v){'"'+($v -replace '(\\*)"','$1$1\"' -replace '(\\+)$','$1$1')+'"'}
function Build-Args($c){$a=@('--address',$c.Address,'--port',$c.Port);if($c.Upstream){$a+=@('--proxy-url',$c.Upstream)};if($c.Sources){$a+='--match-order';$a+=($c.Sources -split '[,\s]+'|Where-Object{$_})};return $a}
function Get-ServerProcess {if(Test-Path $PidPath){$id=0;if([int]::TryParse((Get-Content -Raw $PidPath),[ref]$id)){try{$p=Get-Process -Id $id -ErrorAction Stop;if($p.Path -eq $Exe){return $p}}catch{}};Remove-Item $PidPath -ErrorAction SilentlyContinue};return $null}
function Start-Server($c){
  if(!(Test-Path $Exe)){throw "找不到程序：$Exe"};if(Get-ServerProcess){throw '服务已经运行，请先停止服务，再应用新设置。'}
  $args=(Build-Args $c|ForEach-Object{Quote-Arg ([string]$_)}) -join ' '
  $oldFlac=$env:ENABLE_FLAC;$oldMin=$env:MIN_BR;$oldMax=$env:SELECT_MAX_BR
  try{$env:ENABLE_FLAC=if($c.EnableFlac){'true'}else{'false'};$env:MIN_BR=[string]$c.MinBr;$env:SELECT_MAX_BR=if($c.SelectMaxBr){'true'}else{'false'};$p=Start-Process -FilePath $Exe -ArgumentList $args -WindowStyle Hidden -PassThru -RedirectStandardOutput $LogPath -RedirectStandardError (Join-Path $DataDir 'server-error.log')}
  finally{if($null -eq $oldFlac){Remove-Item Env:ENABLE_FLAC -ErrorAction SilentlyContinue}else{$env:ENABLE_FLAC=$oldFlac};if($null -eq $oldMin){Remove-Item Env:MIN_BR -ErrorAction SilentlyContinue}else{$env:MIN_BR=$oldMin};if($null -eq $oldMax){Remove-Item Env:SELECT_MAX_BR -ErrorAction SilentlyContinue}else{$env:SELECT_MAX_BR=$oldMax}}
  Set-Content -LiteralPath $PidPath -Value $p.Id -Encoding ASCII;Start-Sleep -Milliseconds 500;$p.Refresh();if($p.HasExited){Remove-Item $PidPath -ErrorAction SilentlyContinue;throw "服务启动失败，查看日志：$LogPath"};return $p
}
function Stop-Server{$p=Get-ServerProcess;if($p){Stop-Process -Id $p.Id -Force};Remove-Item $PidPath -ErrorAction SilentlyContinue}
$config=Get-Config
if($Background){try{if(!(Get-ServerProcess)){Start-Server $config|Out-Null}}catch{};exit}

$form=New-Object Windows.Forms.Form;$form.Text='网易云解灰代理';$form.Size=[Drawing.Size]::new(760,800);$form.MinimumSize=[Drawing.Size]::new(760,800);$form.StartPosition='CenterScreen';$form.Font=New-Object Drawing.Font('Microsoft YaHei UI',9);$form.BackColor=[Drawing.Color]::FromArgb(245,247,250);$form.ForeColor=[Drawing.Color]::FromArgb(35,42,52);$form.AutoScaleMode='Dpi';$form.ShowIcon=$true;$form.ShowInTaskbar=$true
$icoPath=Join-Path (Split-Path -Parent $PSCommandPath) 'unm-icon.ico';if(Test-Path $icoPath){$form.Icon=[Drawing.Icon]::new($icoPath)}
$header=New-Object Windows.Forms.Panel;$header.Location=[Drawing.Point]::new(0,0);$header.Size=[Drawing.Size]::new(760,112);$header.BackColor=[Drawing.Color]::White;$header.Anchor='Top,Left,Right';$form.Controls.Add($header)
$title=New-Object Windows.Forms.Label;$title.Text='网易云解灰代理';$title.Font=New-Object Drawing.Font('Microsoft YaHei UI',17,[Drawing.FontStyle]::Bold);$title.Location=[Drawing.Point]::new(28,20);$title.Size=[Drawing.Size]::new(400,34);$header.Controls.Add($title)
$sub=New-Object Windows.Forms.Label;$sub.Text='UnblockNeteaseMusic  ·  本机音乐代理';$sub.ForeColor=[Drawing.Color]::FromArgb(112,121,134);$sub.Location=[Drawing.Point]::new(30,62);$sub.Size=[Drawing.Size]::new(440,24);$header.Controls.Add($sub)
$statusDot=New-Object Windows.Forms.Panel;$statusDot.Location=[Drawing.Point]::new(540,39);$statusDot.Size=[Drawing.Size]::new(11,11);$statusDot.BackColor=[Drawing.Color]::FromArgb(145,153,164);$header.Controls.Add($statusDot)
$status=New-Object Windows.Forms.Label;$status.Location=[Drawing.Point]::new(558,31);$status.Size=[Drawing.Size]::new(160,28);$status.Font=New-Object Drawing.Font('Microsoft YaHei UI',9,[Drawing.FontStyle]::Bold);$header.Controls.Add($status)
$card=New-Object Windows.Forms.Panel;$card.Location=[Drawing.Point]::new(24,130);$card.Size=[Drawing.Size]::new(696,112);$card.BackColor=[Drawing.Color]::White;$card.Anchor='Top,Left,Right';$form.Controls.Add($card)
$section=New-Object Windows.Forms.Label;$section.Text='代理设置';$section.Font=New-Object Drawing.Font('Microsoft YaHei UI',11,[Drawing.FontStyle]::Bold);$section.Location=[Drawing.Point]::new(18,13);$section.Size=[Drawing.Size]::new(130,25);$card.Controls.Add($section)
$addressLabel=New-Object Windows.Forms.Label;$addressLabel.Text='监听地址';$addressLabel.Location=[Drawing.Point]::new(20,55);$addressLabel.Size=[Drawing.Size]::new(80,24);$card.Controls.Add($addressLabel)
$address=New-Object Windows.Forms.TextBox;$address.Location=[Drawing.Point]::new(100,51);$address.Size=[Drawing.Size]::new(170,28);$address.Text=[string]$config.Address;$card.Controls.Add($address)
$portLabel=New-Object Windows.Forms.Label;$portLabel.Text='端口';$portLabel.Location=[Drawing.Point]::new(300,55);$portLabel.Size=[Drawing.Size]::new(45,24);$card.Controls.Add($portLabel)
$port=New-Object Windows.Forms.TextBox;$port.Location=[Drawing.Point]::new(345,51);$port.Size=[Drawing.Size]::new(90,28);$port.Text=[string]$config.Port;$card.Controls.Add($port)
$upLabel=New-Object Windows.Forms.Label;$upLabel.Text='上游代理（可选）';$upLabel.Location=[Drawing.Point]::new(455,55);$upLabel.Size=[Drawing.Size]::new(115,24);$card.Controls.Add($upLabel)
$upstream=New-Object Windows.Forms.TextBox;$upstream.Location=[Drawing.Point]::new(570,51);$upstream.Size=[Drawing.Size]::new(112,28);$upstream.Text=[string]$config.Upstream;$card.Controls.Add($upstream)
$qualityCard=New-Object Windows.Forms.Panel;$qualityCard.Location=[Drawing.Point]::new(24,258);$qualityCard.Size=[Drawing.Size]::new(696,92);$qualityCard.BackColor=[Drawing.Color]::White;$qualityCard.Anchor='Top,Left,Right';$form.Controls.Add($qualityCard)
$qualityTitle=New-Object Windows.Forms.Label;$qualityTitle.Text='音质';$qualityTitle.Font=New-Object Drawing.Font('Microsoft YaHei UI',11,[Drawing.FontStyle]::Bold);$qualityTitle.Location=[Drawing.Point]::new(18,12);$qualityTitle.Size=[Drawing.Size]::new(80,24);$qualityCard.Controls.Add($qualityTitle)
$flac=New-Object Windows.Forms.CheckBox;$flac.Text='启用无损音质';$flac.Location=[Drawing.Point]::new(20,49);$flac.Size=[Drawing.Size]::new(130,24);$flac.Checked=[bool]$config.EnableFlac;$qualityCard.Controls.Add($flac)
$maxbr=New-Object Windows.Forms.CheckBox;$maxbr.Text='多音源中选最高码率';$maxbr.Location=[Drawing.Point]::new(180,49);$maxbr.Size=[Drawing.Size]::new(180,24);$maxbr.Checked=[bool]$config.SelectMaxBr;$qualityCard.Controls.Add($maxbr)
$minLabel=New-Object Windows.Forms.Label;$minLabel.Text='最低码率';$minLabel.Location=[Drawing.Point]::new(405,51);$minLabel.Size=[Drawing.Size]::new(72,22);$qualityCard.Controls.Add($minLabel)
$minbr=New-Object Windows.Forms.ComboBox;$minbr.DropDownStyle='DropDownList';$minbr.Location=[Drawing.Point]::new(485,46);$minbr.Size=[Drawing.Size]::new(165,28);[void]$minbr.Items.AddRange(@('不限','128 kbps','192 kbps','320 kbps'));$qualityLabels=@{'0'='不限';'128000'='128 kbps';'192000'='192 kbps';'320000'='320 kbps'};$minbr.SelectedItem=$qualityLabels[[string]$config.MinBr];if($null -eq $minbr.SelectedItem){$minbr.SelectedItem='320 kbps'};$qualityCard.Controls.Add($minbr)
$sourceCard=New-Object Windows.Forms.Panel;$sourceCard.Location=[Drawing.Point]::new(24,366);$sourceCard.Size=[Drawing.Size]::new(696,302);$sourceCard.BackColor=[Drawing.Color]::White;$sourceCard.Anchor='Top,Left,Right';$form.Controls.Add($sourceCard)
$sourceTitle=New-Object Windows.Forms.Label;$sourceTitle.Text='选择音源';$sourceTitle.Font=New-Object Drawing.Font('Microsoft YaHei UI',11,[Drawing.FontStyle]::Bold);$sourceTitle.Location=[Drawing.Point]::new(18,14);$sourceTitle.Size=[Drawing.Size]::new(130,25);$sourceCard.Controls.Add($sourceTitle)
$sourceHint=New-Object Windows.Forms.Label;$sourceHint.Text='默认音源已预选；带说明的音源可能需要登录凭据或额外工具。';$sourceHint.ForeColor=[Drawing.Color]::FromArgb(112,121,134);$sourceHint.Location=[Drawing.Point]::new(18,43);$sourceHint.Size=[Drawing.Size]::new(650,23);$sourceCard.Controls.Add($sourceHint)
$sourceList=@(@('kugou','酷狗音乐','默认启用'),@('bodian','波点音乐','默认启用'),@('migu','咪咕音乐','需 Cookie'),@('ytdlp','YouTube（yt-dlp）','需安装 yt-dlp'),@('qq','QQ 音乐','需登录 Cookie'),@('kuwo','酷我音乐',''),@('joox','JOOX','需 Cookie / 部分地区'),@('youtube','YouTube（内置解析）','需境外 IP'),@('youtubedl','YouTube（youtube-dl）','需安装 youtube-dl'),@('bilibili','B 站音乐',''),@('bilivideo','B 站视频音源',''),@('pyncmd','第三方网易云 API','第三方服务'))
$selected=@{};if([string]$config.Sources){foreach($k in ([string]$config.Sources -split '[,\s]+')){$selected[$k]=$true}}else{foreach($k in @('kugou','bodian','migu','ytdlp')){$selected[$k]=$true}};$sourceChecks=@{}
for($i=0;$i -lt $sourceList.Count;$i++){$col=[math]::Floor($i/6);$row=$i%6;$x=24+($col*330);$y=78+($row*34);$cb=New-Object Windows.Forms.CheckBox;$cb.Text=$sourceList[$i][1];$cb.Tag=$sourceList[$i][0];$cb.Location=[Drawing.Point]::new($x,$y);$cb.Size=[Drawing.Size]::new(180,25);$cb.Checked=[bool]$selected[$sourceList[$i][0]];$cb.FlatStyle='Flat';$sourceCard.Controls.Add($cb);$sourceChecks[$sourceList[$i][0]]=$cb;if($sourceList[$i][2]){$hint=New-Object Windows.Forms.Label;$hint.Text=$sourceList[$i][2];$hint.ForeColor=[Drawing.Color]::FromArgb(135,143,154);$hint.Font=New-Object Drawing.Font('Microsoft YaHei UI',7);$hint.Location=[Drawing.Point]::new($x+180,$y+3);$hint.Size=[Drawing.Size]::new(142,20);$sourceCard.Controls.Add($hint)}}
$footer=New-Object Windows.Forms.Panel;$footer.Location=[Drawing.Point]::new(24,682);$footer.Size=[Drawing.Size]::new(696,82);$footer.BackColor=[Drawing.Color]::Transparent;$footer.Anchor='Bottom,Left,Right';$form.Controls.Add($footer)
$auto=New-Object Windows.Forms.CheckBox;$auto.Text='登录 Windows 后自动启动';$auto.Location=[Drawing.Point]::new(2,8);$auto.Size=[Drawing.Size]::new(230,26);$auto.Checked=[bool]$config.Autostart;$footer.Controls.Add($auto)
$tip=New-Object Windows.Forms.Label;$tip.Text='客户端代理：127.0.0.1:8080';$tip.ForeColor=[Drawing.Color]::FromArgb(112,121,134);$tip.Location=[Drawing.Point]::new(2,39);$tip.Size=[Drawing.Size]::new(340,22);$footer.Controls.Add($tip)
function Style-Button($b,[bool]$primary=$false){$b.FlatStyle='Flat';$b.FlatAppearance.BorderSize=0;$b.BackColor=if($primary){[Drawing.Color]::FromArgb(214,43,54)}else{[Drawing.Color]::FromArgb(235,238,242)};$b.ForeColor=if($primary){[Drawing.Color]::White}else{[Drawing.Color]::FromArgb(45,52,61)};$b.Font=New-Object Drawing.Font('Microsoft YaHei UI',9,[Drawing.FontStyle]::Bold);$b.Cursor='Hand'}
$save=New-Object Windows.Forms.Button;$save.Text='保存设置';$save.Location=[Drawing.Point]::new(362,20);$save.Size=[Drawing.Size]::new(100,38);Style-Button $save;$footer.Controls.Add($save)
$start=New-Object Windows.Forms.Button;$start.Text='启动服务';$start.Location=[Drawing.Point]::new(472,20);$start.Size=[Drawing.Size]::new(110,38);Style-Button $start $true;$footer.Controls.Add($start)
$stop=New-Object Windows.Forms.Button;$stop.Text='停止服务';$stop.Location=[Drawing.Point]::new(592,20);$stop.Size=[Drawing.Size]::new(100,38);Style-Button $stop;$footer.Controls.Add($stop)
function Read-FormConfig{$chosen=@();foreach($item in $sourceList){if($sourceChecks[$item[0]].Checked){$chosen+=$item[0]}};$minValues=@{'不限'='0';'128 kbps'='128000';'192 kbps'='192000';'320 kbps'='320000'};[ordered]@{Address=$address.Text.Trim();Port=$port.Text.Trim();Upstream=$upstream.Text.Trim();Sources=($chosen -join ' ');Autostart=$auto.Checked;EnableFlac=$flac.Checked;MinBr=$minValues[[string]$minbr.SelectedItem];SelectMaxBr=$maxbr.Checked}}
function Save-FormConfig{$c=Read-FormConfig;if($c.Address -eq '' -or $c.Port -notmatch '^\d{1,5}$' -or [int]$c.Port -lt 1 -or [int]$c.Port -gt 65535){throw '监听地址不能为空，端口必须为 1 到 65535。'};$c|ConvertTo-Json|Set-Content -LiteralPath $ConfigPath -Encoding UTF8;Set-Autostart ([bool]$c.Autostart);return $c}
function Refresh-Status{if(Get-ServerProcess){$status.Text='服务运行中';$status.ForeColor=[Drawing.Color]::FromArgb(36,142,94);$statusDot.BackColor=[Drawing.Color]::FromArgb(36,175,112)}else{$status.Text='服务已停止';$status.ForeColor=[Drawing.Color]::FromArgb(112,121,134);$statusDot.BackColor=[Drawing.Color]::FromArgb(145,153,164)};$tip.Text=('客户端代理：{0}:{1}' -f $address.Text,$port.Text)}
$save.Add_Click({try{$null=Save-FormConfig;[Windows.Forms.MessageBox]::Show('设置已保存。','完成')|Out-Null;Refresh-Status}catch{[Windows.Forms.MessageBox]::Show($_.Exception.Message,'设置错误')|Out-Null}})
$start.Add_Click({try{$c=Save-FormConfig;Start-Server $c|Out-Null;Refresh-Status}catch{[Windows.Forms.MessageBox]::Show($_.Exception.Message,'启动失败')|Out-Null}})
$stop.Add_Click({Stop-Server;Refresh-Status});$form.Add_Shown({$ih=$form.Icon.Handle;[void][UnmTaskbarIcon]::SendMessage($form.Handle,0x80,[IntPtr]1,$ih);[void][UnmTaskbarIcon]::SendMessage($form.Handle,0x80,[IntPtr]0,$ih);[UnmTaskbarIcon]::SetCurrentProcessExplicitAppUserModelID('UnblockNeteaseMusic.GUI');Refresh-Status});$timer=New-Object Windows.Forms.Timer;$timer.Interval=2000;$timer.Add_Tick({Refresh-Status});$timer.Start()
try { $null=Save-FormConfig } catch {}
[UnmTaskbarIcon]::SetCurrentProcessExplicitAppUserModelID('UnblockNeteaseMusic.GUI');$null=$form.Handle;$ih=$form.Icon.Handle;[void][UnmTaskbarIcon]::SendMessage($form.Handle,0x80,[IntPtr]1,$ih);[void][UnmTaskbarIcon]::SendMessage($form.Handle,0x80,[IntPtr]0,$ih);$form.Show();[Windows.Forms.Application]::Run($form)
