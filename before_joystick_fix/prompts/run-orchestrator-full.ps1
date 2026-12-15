Set-Location 'D:\game'
New-Item -ItemType File -Force 'D:\game\design_ref\.gdignore' | Out-Null
Get-Content -Raw -Encoding UTF8 'D:\game\prompts\prompt-orchestrator-full.md' | & "$env:LOCALAPPDATA\agy\bin\agy.exe" --model gemini-4-neon-high --dangerously-skip-permissions --print-timeout 180m *> 'D:\game\logs\orchestrator-full.log'
"DONE exit=$LASTEXITCODE" | Out-File -Append -Encoding UTF8 'D:\game\logs\orchestrator-full.log'
