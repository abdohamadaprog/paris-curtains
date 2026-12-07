param(
  [string]$ProjectPath = 'D:\dev\Apps-Flutter\paris_curtian_app\paris_curtian_app',
  [string]$DeviceId = 'UWS45PCYXWQKBABE',
  [string]$FlutterBat = 'D:\dev\flutter\bin\flutter.bat'
)

$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $ProjectPath

$logPath = Join-Path $ProjectPath 'tool\auto_hot_reload.log'
$global:autoHotLogPath = $logPath
function global:Log([string]$msg) {
  Add-Content -LiteralPath $global:autoHotLogPath -Value ("[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $msg)
}

Log '=== auto_hot_reload START ==='

try {
  $psi = [System.Diagnostics.ProcessStartInfo]::new()
  $psi.FileName = 'cmd.exe'
  $psi.Arguments = '/c ""' + $FlutterBat + '" run -d ' + $DeviceId + ' --debug"'
  $psi.WorkingDirectory = $ProjectPath
  $psi.UseShellExecute = $false
  $psi.RedirectStandardInput = $true
  $psi.RedirectStandardOutput = $true
  $psi.RedirectStandardError = $true
  $psi.CreateNoWindow = $true

  $proc = [System.Diagnostics.Process]::new()
  $proc.StartInfo = $psi

  $outHandler = [System.Diagnostics.DataReceivedEventHandler]{
    param($sender, $e)
    if ($e.Data) { Log ("OUT  " + $e.Data) }
  }
  $errHandler = [System.Diagnostics.DataReceivedEventHandler]{
    param($sender, $e)
    if ($e.Data) { Log ("ERR  " + $e.Data) }
  }
  $proc.add_OutputDataReceived($outHandler)
  $proc.add_ErrorDataReceived($errHandler)

  $null = $proc.Start()
  $proc.BeginOutputReadLine()
  $proc.BeginErrorReadLine()

  $global:autoHotWriter = $proc.StandardInput
  $global:autoHotWriter.AutoFlush = $true
  $global:autoHotLastReload = [DateTime]::MinValue
  Log 'flutter run started'

  # أول بناء بياخد وقت؛ ما نفعّل الـ watcher إلا لما flutter يقول إن الـ hot reload جاهز.
  $ready = $false
  for ($i = 0; $i -lt 180 -and -not $proc.HasExited; $i++) {
    Start-Sleep -Seconds 1
    if (Test-Path -LiteralPath $logPath) {
      $tail = Get-Content -LiteralPath $logPath -Tail 60 -ErrorAction SilentlyContinue
      if ($tail -match 'Hot reload') {
        $ready = $true
        break
      }
    }
  }

  if ($ready -and -not $proc.HasExited) {
    Log 'Hot reload is ready; watching lib/**/*.dart'

    $watcher = [System.IO.FileSystemWatcher]::new()
    $watcher.Path = Join-Path $ProjectPath 'lib'
    $watcher.Filter = '*.dart'
    $watcher.IncludeSubdirectories = $true
    $watcher.NotifyFilter = ([System.IO.NotifyFilters]::LastWrite -bor [System.IO.NotifyFilters]::FileName)

    $reloadAction = {
      param($sender, $e)
      $now = Get-Date
      if (($now - $global:autoHotLastReload).TotalMilliseconds -lt 900) { return }
      $global:autoHotLastReload = $now
      Start-Sleep -Milliseconds 350
      try {
        Log ("FILE " + $e.ChangeType + " " + $e.Name + " -> hot reload")
        $global:autoHotWriter.WriteLine('r')
        $global:autoHotWriter.Flush()
      } catch {
        Log ("RELOAD FAILED " + $_.Exception.Message)
      }
    }

    Register-ObjectEvent -InputObject $watcher -EventName Changed  -Action $reloadAction | Out-Null
    Register-ObjectEvent -InputObject $watcher -EventName Created  -Action $reloadAction | Out-Null
    Register-ObjectEvent -InputObject $watcher -EventName Renamed  -Action $reloadAction | Out-Null
    Register-ObjectEvent -InputObject $watcher -EventName Deleted  -Action $reloadAction | Out-Null
    $watcher.EnableRaisingEvents = $true
  } else {
    Log 'WARNING: flutter run did not become ready (or exited).'
  }

  while (-not $proc.HasExited) {
    Start-Sleep -Seconds 2
  }

  Log ("=== auto_hot_reload END (exit " + $proc.ExitCode + ") ===")
} catch {
  Log ("FATAL " + $_.Exception.ToString())
  throw
}
