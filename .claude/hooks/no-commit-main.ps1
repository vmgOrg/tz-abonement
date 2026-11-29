# Хук Claude Code для события PreToolUse.
# Запрещает git commit на ветке main: правки попадают в main только через
# запрос на слияние (CLAUDE.md), а не прямым коммитом.
$ErrorActionPreference = "Stop"
try {
    $raw = [Console]::In.ReadToEnd()
    if ($raw -and $raw.Trim()) {
        $event = $raw | ConvertFrom-Json
        $tool = $event.tool_name
        $command = $event.tool_input.command
        if (($tool -eq "Bash" -or $tool -eq "PowerShell") -and $command) {
            if ($command -match '^\s*git\s+commit(\s|$)') {
                $projectDir = $env:CLAUDE_PROJECT_DIR
                if (-not $projectDir) { $projectDir = (Get-Location).Path }
                $branch = (& git -C $projectDir branch --show-current 2>$null | Select-Object -First 1)
                if ($branch -and $branch.Trim() -eq "main") {
                    $reason = "Коммит в main запрещён политикой команды: создай ветку tz/<раздел>-<тема> и сделай правку там"
                    $json = ([ordered]@{
                            hookSpecificOutput = [ordered]@{
                                hookEventName            = "PreToolUse"
                                permissionDecision       = "deny"
                                permissionDecisionReason = $reason
                            }
                        } | ConvertTo-Json -Compress -Depth 10)
                    $bytes = [System.Text.Encoding]::UTF8.GetBytes($json + "`n")
                    [Console]::OpenStandardOutput().Write($bytes, 0, $bytes.Length)
                }
            }
        }
    }
}
catch {
    # Ошибка хука не должна блокировать работу: выходим без вывода.
}
exit 0
