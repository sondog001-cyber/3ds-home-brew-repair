# Windows local AI bootstrap (stage 1)
# Run as normal user. Re-run after failures. No public listener.
param([string]$Root="$env:LOCALAPPDATA\LocalAI",[string]$Model="qwen3.5:4b",[switch]$SkipModel)
$ErrorActionPreference='Stop'
New-Item -ItemType Directory -Force $Root | Out-Null
Start-Transcript -Path (Join-Path $Root ("setup-"+(Get-Date -Format yyyyMMdd-HHmmss)+".log"))
function Run($exe,[string[]]$arguments) {
  & $exe @arguments
  if ($LASTEXITCODE -ne 0) { throw "$exe failed ($LASTEXITCODE)" }
}
function RefreshPath {
  $env:Path=[Environment]::GetEnvironmentVariable('Path','Machine')+';'+[Environment]::GetEnvironmentVariable('Path','User')+';'+$env:Path
}
try {
  Write-Progress -Activity 'Local AI' -Status 'Hardware checks' -PercentComplete 10
  if (!(Get-Command winget -ErrorAction SilentlyContinue)) { throw 'Install Microsoft App Installer first.' }
  if (!(Get-Command nvidia-smi -ErrorAction SilentlyContinue)) { throw 'Install current NVIDIA driver first.' }
  Run 'nvidia-smi' @('--query-gpu=name,memory.total,driver_version','--format=csv')
  $drive=Get-Item $Root
  if ($drive.PSDrive.Free -lt 15GB) { throw 'At least 15 GB free required for chat stage.' }
  Write-Progress -Activity 'Local AI' -Status 'Inference runtime' -PercentComplete 30
  if (!(Get-Command ollama -ErrorAction SilentlyContinue)) {
    Run 'winget' @('install','--id','Ollama.Ollama','-e','--accept-package-agreements','--accept-source-agreements')
    RefreshPath
  }
  $ollama=(Get-Command ollama -ErrorAction Stop).Source
  [Environment]::SetEnvironmentVariable('OLLAMA_HOST','127.0.0.1:11434','User')
  [Environment]::SetEnvironmentVariable('OLLAMA_NUM_PARALLEL','1','User')
  [Environment]::SetEnvironmentVariable('OLLAMA_MAX_LOADED_MODELS','1','User')
  [Environment]::SetEnvironmentVariable('OLLAMA_CONTEXT_LENGTH','4096','User')
  $env:OLLAMA_HOST='127.0.0.1:11434'
  $env:OLLAMA_NUM_PARALLEL='1'
  $env:OLLAMA_MAX_LOADED_MODELS='1'
  $env:OLLAMA_CONTEXT_LENGTH='4096'
  $listeners=Get-NetTCPConnection -LocalPort 11434 -State Listen -ErrorAction SilentlyContinue
  if ($listeners | Where-Object {$_.LocalAddress -notin @('127.0.0.1','::1')}) { throw 'Unsafe existing Ollama listener; stop it before continuing.' }
  if (!$listeners) { Start-Process $ollama -ArgumentList 'serve' -WindowStyle Hidden }
  $ready=$false
  for($i=0;$i -lt 30;$i++){try { Invoke-RestMethod 'http://127.0.0.1:11434/api/tags' -TimeoutSec 2 | Out-Null; $ready=$true; break } catch { Start-Sleep 2 }}
  if (!$ready) { throw 'Ollama did not start.' }
  Write-Progress -Activity 'Local AI' -Status 'Model download' -PercentComplete 60
  if (!$SkipModel) {
    $tags=Invoke-RestMethod 'http://127.0.0.1:11434/api/tags'
    if ($Model -notin @($tags.models.name)) { Run $ollama @('pull',$Model) }
    $body=@{model=$Model;prompt='Return only the sum of 12, 25 and 8.';stream=$false;keep_alive=0;options=@{num_ctx=4096;num_predict=128}} | ConvertTo-Json
    $result=Invoke-RestMethod 'http://127.0.0.1:11434/api/generate' -Method Post -ContentType 'application/json' -Body $body -TimeoutSec 300
    if ($result.response -notmatch '\b45\b') { throw 'Synthetic inference check failed.' }
    Write-Host 'Synthetic inference passed.'
  }
  Write-Progress -Activity 'Local AI' -Completed
  Write-Host 'Chat runtime stage complete. UI, image runtime and private queue are separate pending stages.'
} catch { Write-Warning $_; Write-Warning 'Correct the reported issue and rerun this script; installed packages and models are retained.'; throw }
finally { Stop-Transcript }
