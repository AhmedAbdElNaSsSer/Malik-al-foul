Set-Location 'D:\game'
Get-Content -Raw -Encoding UTF8 'D:\game\prompts\prompt-touch.md' | & "$env:LOCALAPPDATA\agy\bin\agy.exe" --model gemini-4-neon-high --dangerously-skip-permissions --print-timeout 90m *> 'D:\game\logs\orchestrator-touch.log'
"DONE exit=$LASTEXITCODE" | Out-File -Append -Encoding UTF8 'D:\game\logs\orchestrator-touch.log'
