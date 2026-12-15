Set-Location 'D:\game'
Get-Content -Raw -Encoding UTF8 'D:\game\prompts\prompt-audit-continue.md' | & "$env:LOCALAPPDATA\agy\bin\agy.exe" --model gemini-4-hydrogen-high --dangerously-skip-permissions --print-timeout 120m *> 'D:\game\logs\orchestrator-audit2.log'
"DONE exit=$LASTEXITCODE" | Out-File -Append -Encoding UTF8 'D:\game\logs\orchestrator-audit2.log'

