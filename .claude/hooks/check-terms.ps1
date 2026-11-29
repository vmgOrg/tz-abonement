# Хук Claude Code для события PostToolUse.
# Напоминает, что в тексте требований (tz/) не должно быть слов «удобный»,
# «быстрый», «и т. д.» без числа (CLAUDE.md). Не блокирует: печатает только
# системное сообщение, код выхода 0.
$ErrorActionPreference = "Stop"
try {
    $raw = [Console]::In.ReadToEnd()
    if ($raw -and $raw.Trim()) {
        $event = $raw | ConvertFrom-Json
        $filePath = $event.tool_input.file_path
        if ($filePath) {
            $norm = $filePath -replace '\\', '/'
            if ($norm -match '(^|/)tz/') {
                $projectDir = $env:CLAUDE_PROJECT_DIR
                if (-not $projectDir) { $projectDir = (Get-Location).Path }
                if ([System.IO.Path]::IsPathRooted($filePath)) {
                    $full = $filePath
                } else {
                    $full = Join-Path $projectDir $filePath
                }
                if (Test-Path -LiteralPath $full) {
                    $content = [System.IO.File]::ReadAllText($full, [System.Text.Encoding]::UTF8)
                    if ($content -match 'удобн|быстр|и\s+т\.\s*д\.') {
                        $msg = "Текст требований: без слов «удобный», «быстрый», «и т. д.» (CLAUDE.md) — найди и замени в изменённом файле"
                        $json = ([ordered]@{ systemMessage = $msg } | ConvertTo-Json -Compress -Depth 10)
                        $bytes = [System.Text.Encoding]::UTF8.GetBytes($json + "`n")
                        [Console]::OpenStandardOutput().Write($bytes, 0, $bytes.Length)
                    }
                }
            }
        }
    }
}
catch {
    # Ошибка хука не должна блокировать работу: выходим без вывода.
}
exit 0
