Set-Location 'D:\game'
Get-Content -Raw -Encoding UTF8 'D:\game\prompts\prompt-main-menu.md' | & "$env:LOCALAPPDATA\agy\bin\agy.exe" --model gemini-4-neon-high --dangerously-skip-permissions --print-timeout 120m *> 'D:\game\logs\orchestrator-menu.log'
"DONE exit=$LASTEXITCODE" | Out-File -Append -Encoding UTF8 'D:\game\logs\orchestrator-menu.log'
