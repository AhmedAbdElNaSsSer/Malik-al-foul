$ErrorActionPreference = 'Continue'
Set-Location 'D:\game'
New-Item -ItemType Directory -Force -Path 'D:\game\logs','D:\game\status' | Out-Null
$agy = "$env:LOCALAPPDATA\agy\bin\agy.exe"
$jobs = @(
  @{n='A'; m='gemini-4-neon-high'},
  @{n='B'; m='gemini-4-hydrogen-high'},
  @{n='C'; m='gemini-4-hydrogen-high'},
  @{n='D'; m='gemini-4-hydrogen-high'}
)
foreach ($j in $jobs) {
  $prompt = Get-Content -Raw -Encoding UTF8 ("D:\game\prompts\prompt-" + $j.n + ".md")
  $pf = "D:\game\prompts\run-" + $j.n + ".ps1"
  $body = "Set-Location 'D:\game'`$p = Get-Content -Raw -Encoding UTF8 'D:\game\prompts\prompt-$($j.n).md'`r`n& '$agy' -p `$p --model $($j.m) --dangerously-skip-permissions --print-timeout 25m *> 'D:\game\logs\worker-$($j.n).log'`r`n'DONE exit=' + `$LASTEXITCODE | Out-File -Append 'D:\game\logs\worker-$($j.n).log'`r`n"
  Set-Content -Path $pf -Value $body -Encoding UTF8
  $proc = Start-Process powershell -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File',$pf -WindowStyle Hidden -PassThru
  "started worker $($j.n) model $($j.m) pid $($proc.Id)"
}
