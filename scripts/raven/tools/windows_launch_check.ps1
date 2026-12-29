# Start the exported Windows game, wait, take a picture of the desktop and check
# that the game is still open and has written no errors.
param([Parameter(Mandatory)][string]$Game, [Parameter(Mandatory)][string]$Out, [int]$Seconds = 25)
$ErrorActionPreference = 'Stop'
New-Item -ItemType Directory -Force $Out | Out-Null
$log = Join-Path (Resolve-Path $Out) 'game.log'
$process = Start-Process (Resolve-Path $Game) -ArgumentList '--log-file', "`"$log`"" -PassThru
Start-Sleep $Seconds
$process.Refresh()
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$screen = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
$picture = New-Object System.Drawing.Bitmap $screen.Width, $screen.Height
[System.Drawing.Graphics]::FromImage($picture).CopyFromScreen(0, 0, 0, 0, $picture.Size)
$picture.Save((Join-Path (Resolve-Path $Out) 'windows.png'))
if (Test-Path $log) { Get-Content $log }
if ($process.HasExited) { throw "The game closed by itself, exit code $($process.ExitCode)" }
$title = $process.MainWindowTitle
$process.CloseMainWindow() | Out-Null
if (-not $process.WaitForExit(10000)) { $process.Kill(); throw 'The game did not close when its window was closed' }
if ($title -ne 'Raven Manor') { throw "Unexpected window: '$title'" }
if (Select-String -Path $log -Pattern 'SCRIPT ERROR|Parse Error' -Quiet) { throw 'Errors in the game log' }
Write-Output 'PASS on Windows: the game started, stayed open and closed normally'
