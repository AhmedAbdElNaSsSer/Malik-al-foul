Set-Location 'D:\game'
Get-Content -Raw -Encoding UTF8 'D:\game\prompts\prompt-redesign-step1.md' | & "$env:LOCALAPPDATA\agy\bin\agy.exe" --model gemini-4-hydrogen-medium --effort medium --dangerously-skip-permissions --print-timeout 120m *> 'D:\game\logs\step1-worker.log'
"DONE exit=$LASTEXITCODE" | Out-File -Append -Encoding UTF8 'D:\game\logs\step1-worker.log'
