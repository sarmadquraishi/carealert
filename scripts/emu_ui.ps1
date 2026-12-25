param(
  [string]$Action = "dump",
  [string]$Desc = "",
  [string]$Text = "",
  [int]$X = 0,
  [int]$Y = 0,
  [string]$Shot = ""
)

$adb = "C:\Users\msarm\AppData\Local\Android\sdk\platform-tools\adb.exe"
$xmlPath = "D:\MC 3\screenshots\_tmp_ui.xml"

function Dump-Ui {
  & $adb shell uiautomator dump /sdcard/ui.xml | Out-Null
  & $adb pull /sdcard/ui.xml $xmlPath | Out-Null
}

function Get-Center([string]$bounds) {
  if ($bounds -notmatch '\[(\d+),(\d+)\]\[(\d+),(\d+)\]') { return $null }
  $x1 = [int]$Matches[1]; $y1 = [int]$Matches[2]; $x2 = [int]$Matches[3]; $y2 = [int]$Matches[4]
  return @{ X = [int](($x1 + $x2) / 2); Y = [int](($y1 + $y2) / 2) }
}

if ($Shot) {
  & $adb shell screencap -p /sdcard/carealert_shot.png | Out-Null
  & $adb pull /sdcard/carealert_shot.png $Shot | Out-Null
}

if ($Action -eq "dump" -or $Action -eq "tap" -or $Action -eq "type") {
  Dump-Ui
}

if ($Action -eq "dump") {
  [xml]$xml = Get-Content $xmlPath
  $xml.SelectNodes("//node") | ForEach-Object {
    $d = $_.GetAttribute("content-desc")
    $t = $_.GetAttribute("text")
    $c = $_.GetAttribute("class")
    $b = $_.GetAttribute("bounds")
    if ($d -or $t -or $c -match "EditText|Button") {
      "{0} | {1} | {2} | {3}" -f $c, $d, $t, $b
    }
  }
  exit 0
}

if ($Action -eq "tap") {
  [xml]$xml = Get-Content $xmlPath
  $node = $xml.SelectNodes("//node") | Where-Object {
    $_.GetAttribute("content-desc") -eq $Desc -or $_.GetAttribute("text") -eq $Desc
  } | Select-Object -First 1
  if (-not $node) {
    Write-Host "NOT FOUND: $Desc"
    exit 1
  }
  $center = Get-Center $node.GetAttribute("bounds")
  & $adb shell input tap $center.X $center.Y
  Write-Host "tapped $Desc at $($center.X),$($center.Y)"
  exit 0
}

if ($Action -eq "tapxy") {
  & $adb shell input tap $X $Y
  Write-Host "tapped $X,$Y"
  exit 0
}

if ($Action -eq "type") {
  $escaped = $Text -replace ' ', '%s'
  & $adb shell input text $escaped
  Write-Host "typed"
  exit 0
}

if ($Action -eq "shot") {
  exit 0
}
