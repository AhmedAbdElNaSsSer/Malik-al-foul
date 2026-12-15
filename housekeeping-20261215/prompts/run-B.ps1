Set-Location 'D:\game'
Get-Content -Raw -Encoding UTF8 'D:\game\prompts\prompt-B.md' | & "$env:LOCALAPPDATA\agy\bin\agy.exe" --model gemini-4-hydrogen-high --dangerously-skip-permissions --print-timeout 25m *> 'D:\game\logs\worker-B.log'
"DONE exit=$LASTEXITCODE" | Out-File -Append -Encoding UTF8 'D:\game\logs\worker-B.log'
