#Requires -Version 5.1
<#
.SYNOPSIS
  Mide tokens/segundo de cada modelo con un prompt de coding realista.
#>

[CmdletBinding()]
param(
  [string[]]$Models = @('qwen3-coder-cc','qwen-coder-fast','qwen3-think','qwen2.5-coder:7b','qwen3:32b'),
  [string]$Prompt = 'Escribe en TypeScript una funcion debounce con tipos genericos correctos. Solo el codigo, sin explicacion.'
)

$ErrorActionPreference = 'Continue'
$results = @()

foreach ($m in $Models) {
  Write-Host ""
  Write-Host "==> $m" -ForegroundColor Cyan

  $body = @{
    model = $m
    messages = @(@{ role = 'user'; content = $Prompt })
    stream = $false
    options = @{ num_predict = 256 }
  } | ConvertTo-Json -Depth 5

  $sw = [Diagnostics.Stopwatch]::StartNew()
  try {
    $r = Invoke-RestMethod -Uri 'http://127.0.0.1:11434/api/chat' `
         -Method POST -Body $body -ContentType 'application/json' -TimeoutSec 300
    $sw.Stop()

    $evalCount = $r.eval_count
    $evalDurNs = $r.eval_duration
    $tps = if ($evalDurNs -gt 0) { [math]::Round($evalCount / ($evalDurNs / 1e9), 1) } else { 0 }

    Write-Host ("  tokens generados : {0}" -f $evalCount)
    Write-Host ("  tiempo total     : {0:N1}s" -f ($sw.Elapsed.TotalSeconds))
    Write-Host ("  tok/s            : {0}" -f $tps) -ForegroundColor Green

    $results += [PSCustomObject]@{
      Model = $m
      Tokens = $evalCount
      Seconds = [math]::Round($sw.Elapsed.TotalSeconds, 1)
      TokensPerSec = $tps
    }
  } catch {
    Write-Host "  fallo: $($_.Exception.Message)" -ForegroundColor Red
    $results += [PSCustomObject]@{ Model = $m; Tokens = 0; Seconds = 0; TokensPerSec = 0 }
  }
}

Write-Host ""
Write-Host "==> Ranking" -ForegroundColor Cyan
$results | Sort-Object TokensPerSec -Descending | Format-Table -AutoSize
