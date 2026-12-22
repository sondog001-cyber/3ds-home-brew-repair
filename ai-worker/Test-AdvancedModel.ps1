# Optional advanced MoE benchmark; no downloads or worker activation.
param(
 [Parameter(Mandatory=$true)][string]$LlamaCli,
 [Parameter(Mandatory=$true)][string]$Gguf,
 [int[]]$GpuLayers=@(8,16,24),
 [string]$Root="$env:LOCALAPPDATA\LocalAI"
)
$ErrorActionPreference='Stop'
$exe=(Resolve-Path -LiteralPath $LlamaCli).Path
$model=(Resolve-Path -LiteralPath $Gguf).Path
if ([IO.Path]::GetExtension($model) -ne '.gguf') { throw 'Expected GGUF file.' }
if (!(Get-Command nvidia-smi -ErrorAction SilentlyContinue)) { throw 'NVIDIA driver required.' }
New-Item -ItemType Directory -Force $Root | Out-Null
$log=Join-Path $Root ("moe-"+(Get-Date -Format yyyyMMdd-HHmmss)+".log")
$os=Get-CimInstance Win32_OperatingSystem
$size=(Get-Item -LiteralPath $model).Length
$free=[long]$os.FreePhysicalMemory*1KB
$gpuFree=[long]((& nvidia-smi --query-gpu=memory.free --format=csv,noheader,nounits | Select-Object -First 1).Trim())*1MB
if ($size+2GB -gt $free+$gpuFree) { throw 'Insufficient currently available RAM plus VRAM for conservative benchmark. Close other workloads or choose smaller quantization.' }
$helpText=(& $exe --help 2>&1 | Out-String)
foreach($flag in @('--n-gpu-layers','--ctx-size','--n-predict','--single-turn')) {
 if (!$helpText.Contains($flag)) { throw "Runtime does not advertise $flag; verify build." }
}
foreach($layers in $GpuLayers) {
 Write-Progress -Activity 'MoE benchmark' -Status "GPU layers $layers"
 & nvidia-smi | Out-File $log -Append
 $timer=[Diagnostics.Stopwatch]::StartNew()
 & $exe -m $model --n-gpu-layers $layers --ctx-size 4096 --n-predict 128 --single-turn -p 'Return only the sum of 12, 25 and 8.' 2>&1 | Tee-Object -FilePath $log -Append
 $code=$LASTEXITCODE
 $timer.Stop()
 "Layers=$layers Exit=$code Seconds=$($timer.Elapsed.TotalSeconds)" | Tee-Object -FilePath $log -Append
 if ($code -ne 0) { throw "Benchmark failed; see $log" }
}
Write-Progress -Activity 'MoE benchmark' -Completed
Write-Host "Review accuracy and runtime timing in $log. No profile automatically enabled."
