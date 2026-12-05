# Puts the Wikipedia and other ZIM files on a USB drive from a Windows laptop (Option B).
# The Pi does everything else (software, website, hotspot, and building the map).
# Run from the project folder (the one with manifest.psv):
#   powershell -ExecutionPolicy Bypass -File tools\download-to-usb.ps1
# Safe to run again: finished files are skipped and interrupted downloads resume.
# Nothing on the drive is erased.
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$Root = Split-Path -Parent $PSScriptRoot

# ---- the list of downloads (the same manifest the Pi uses; plain downloads only) ----
$items = @()
foreach ($line in Get-Content (Join-Path $Root 'manifest.psv')) {
  $line = $line.Trim()
  if ($line -eq '' -or $line.StartsWith('#')) { continue }
  $p = $line.Split('|')
  if ($p[1] -ne 'http') { continue }   # the map is built by the Pi, not downloaded here
  $items += [pscustomobject]@{ Id = $p[0]; Size = [double]$p[2]; Def = ($p[3] -eq 'on'); File = $p[4]; Src = $p[5]; Label = $p[6] }
}
if ($items.Count -eq 0) { throw 'No downloads found in manifest.psv.' }

# ---- choose the drive ----
$sys = $env:SystemDrive.TrimEnd(':')
$vols = @(Get-Volume | Where-Object { $_.DriveLetter -and $_.DriveLetter.ToString() -ne $sys -and ($_.DriveType -eq 'Removable' -or $_.DriveType -eq 'Fixed') })
if ($vols.Count -eq 0) { throw 'No external drive found. Plug in the USB drive and try again.' }
Write-Host 'Drives:'
foreach ($v in $vols) {
  Write-Host ('  {0}:  {1}  {2}  {3:N0} GB total, {4:N0} GB free' -f $v.DriveLetter, $v.FileSystemLabel, $v.FileSystem, ($v.Size / 1GB), ($v.SizeRemaining / 1GB))
}
$letter = (Read-Host 'Type the letter of the USB drive to fill (for example E)').Trim().TrimEnd(':').ToUpper()
$vol = $vols | Where-Object { $_.DriveLetter.ToString().ToUpper() -eq $letter }
if (-not $vol) { throw "Drive $letter is not in the list." }
if ($vol.FileSystem -eq 'FAT32') {
  throw 'This drive is FAT32, which cannot hold files over 4GB. Reformat it as exFAT (right-click the drive in File Explorer, Format; this erases it), then run this again.'
}

# ---- choose the content ----
Write-Host ''
Write-Host 'Downloads (* = selected by default):'
for ($i = 0; $i -lt $items.Count; $i++) {
  $mark = ' '; if ($items[$i].Def) { $mark = '*' }
  Write-Host ('{0}{1,2}. {2} (~{3} GB)' -f $mark, ($i + 1), $items[$i].Label, $items[$i].Size)
}
$ans = Read-Host 'Type the numbers to download, separated by spaces (just Enter = all marked *)'
$chosen = @()
if ($ans.Trim() -eq '') { $chosen = @($items | Where-Object { $_.Def }) }
else {
  foreach ($n in ($ans -split '[\s,]+')) {
    if ($n -match '^\d+$' -and [int]$n -ge 1 -and [int]$n -le $items.Count) { $chosen += $items[[int]$n - 1] }
  }
}
if ($chosen.Count -eq 0) { throw 'Nothing selected.' }

$need = ($chosen | Measure-Object -Property Size -Sum).Sum
$free = $vol.SizeRemaining / 1GB
Write-Host ('Selected: about {0} GB. Free on {1}: {2:N0} GB.' -f $need, $letter, $free)
Write-Host 'Leave room for the map (about 35 GB), which the Pi builds onto this drive later.'
if ($need -gt $free) { throw 'Not enough space on the drive. Choose fewer items.' }

# ---- download ----
$Hub = "${letter}:\hub"
$failed = @()
foreach ($it in $chosen) {
  Write-Host ''
  Write-Host ('==> ' + $it.Label) -ForegroundColor Green
  $dest = Join-Path $Hub ($it.File -replace '/', '\')
  New-Item -ItemType Directory -Force -Path (Split-Path $dest) | Out-Null
  if (Test-Path $dest) { Write-Host '[skip] already on the drive'; continue }
  $ok = $false
  & curl.exe -L --fail --retry 5 --retry-delay 5 -C - -o "$dest.part" $it.Src
  if ($LASTEXITCODE -eq 0) {
    if ($dest.EndsWith('.zim') -and (Get-Item "$dest.part").Length -lt 1000000) {
      Write-Host 'The downloaded file is too small, so the link is probably wrong. Fix it in manifest.psv.'
      Remove-Item "$dest.part" -Force
    } else {
      Move-Item -Force "$dest.part" $dest
      $ok = $true
    }
  }
  if (-not $ok) { $failed += $it.Label }
}

Write-Host ''
if ($failed.Count -gt 0) {
  Write-Host ('Not finished: ' + ($failed -join ', ')) -ForegroundColor Yellow
  Write-Host 'Run this script again to retry. Finished files are skipped and downloads resume.' -ForegroundColor Yellow
} else {
  Write-Host 'All done. Eject the drive in Windows (right-click it, Eject), then plug it into the Pi.' -ForegroundColor Green
}
