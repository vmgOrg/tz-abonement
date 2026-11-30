# Хук Claude Code для события PreToolUse.
# Запрещает команды, которые пишут в каталог sources/: редиректы > и >>,
# Set-Content, Out-File, Add-Content, Remove-Item с путём sources.
# Файлы sources/ не редактируются (CLAUDE.md): правки — только в ТЗ,
# глоссарий и журнал решений. Проверка по тексту команды — неполная,
# окончательная защита — CI (SHA256SUMS).
$ErrorActionPreference = "Stop"
try {
    $raw = [Console]::In.ReadToEnd()
    if ($raw -and $raw.Trim()) {
        $event = $raw | ConvertFrom-Json
        $command = $event.tool_input.command
        if ($command) {
            $redirectToSources = $command -match '(>>?|&>)\s*(?<!\w)sources[/\\]'
            $cmdletToSources   = $command -match '\b(?:Set-Content|Out-File|Add-Content|Remove-Item)\b[^|;&]*(?<!\w)sources[/\\]'
            if ($redirectToSources -or $cmdletToSources) {
                $reason = "Файлы sources/ не редактируются (CLAUDE.md): правки — только в ТЗ, глоссарий и журнал решений. Проверка по тексту команды — неполная, окончательная защита — CI (SHA256SUMS)."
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
catch {
    # Ошибка хука не должна блокировать работу: выходим без вывода.
}
exit 0
