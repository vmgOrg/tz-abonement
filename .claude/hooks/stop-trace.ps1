# Хук Claude Code для события Stop.
# Запускает tools/check_trace.py (проверка трассируемости требований раздела 4)
# и передаёт JSON события Stop в него как stdin. Скрипт печатает
# {"status": "pass"|"block", "reason": …} с кодом выхода 0; хук переводит
# отчёт в протокол Stop: если "status" равен "block" — печатает одну строку
# {"decision": "block", "reason": …}, иначе ничего не печатает (остановка
# разрешена). Защита от петли — внутри скрипта (stop_hook_active).
$ErrorActionPreference = "Stop"
try {
    $projectDir = $env:CLAUDE_PROJECT_DIR
    if (-not $projectDir) { $projectDir = (Get-Location).Path }

    # Читаем весь stdin (JSON события Stop).
    $raw = [Console]::In.ReadToEnd()

    $scriptPath = Join-Path $projectDir "tools/check_trace.py"
    if (-not (Test-Path -LiteralPath $scriptPath)) { exit 0 }

    # Запускаем скрипт через временные файлы: перенаправляем stdin/stdout в
    # файлы и читаем отчёт как UTF-8. Это работает одинаково в .NET Framework
    # (PowerShell 5.1) и .NET Core (PowerShell 7), в отличие от свойств
    # ProcessStartInfo.StandardInputEncoding/StandardOutputEncoding, которых
    # в 5.1 нет.
    $inFile  = [System.IO.Path]::GetTempFileName()
    $outFile = [System.IO.Path]::GetTempFileName()
    try {
        [System.IO.File]::WriteAllText($inFile, $raw, (New-Object System.Text.UTF8Encoding $false))
        $proc = Start-Process -FilePath "python" -ArgumentList ('"' + $scriptPath + '"') `
            -WorkingDirectory $projectDir -NoNewWindow -Wait -PassThru `
            -RedirectStandardInput $inFile -RedirectStandardOutput $outFile
        $output = [System.IO.File]::ReadAllText($outFile, [System.Text.Encoding]::UTF8)
    }
    finally {
        Remove-Item -Force $inFile, $outFile -ErrorAction SilentlyContinue
    }

    $trimmed = $output.Trim()
    if ($trimmed) {
        $result = $trimmed | ConvertFrom-Json
        if ($result.status -eq "block") {
            $json = ([ordered]@{
                    decision = "block"
                    reason   = $result.reason
                } | ConvertTo-Json -Compress -Depth 10)
            $bytes = [System.Text.Encoding]::UTF8.GetBytes($json + "`n")
            [Console]::OpenStandardOutput().Write($bytes, 0, $bytes.Length)
        }
    }
}
catch {
    # Ошибка хука не должна зацикливать сессию: останавливаемся без вывода.
}
exit 0
