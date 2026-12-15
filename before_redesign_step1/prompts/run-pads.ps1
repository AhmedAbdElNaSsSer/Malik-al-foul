Set-Location 'D:\game'
# wait for the previous orchestrator (joystick + conveyor round) to finish
while ((Get-Content 'D:\game\logs\orchestrator-joy.log' -Raw -Encoding UTF8 -ErrorAction SilentlyContinue) -notmatch 'DONE exit=') { Start-Sleep 10 }
Get-Content -Raw -Encoding UTF8 'D:\game\prompts\prompt-pads-missions.md' | & "$env:LOCALAPPDATA\agy\bin\agy.exe" --model gemini-4-neon-high --dangerously-skip-permissions --print-timeout 150m *> 'D:\game\logs\orchestrator-pads.log'
"DONE exit=$LASTEXITCODE" | Out-File -Append -Encoding UTF8 'D:\game\logs\orchestrator-pads.log'
