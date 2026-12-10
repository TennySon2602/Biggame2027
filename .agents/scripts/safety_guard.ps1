# PreToolUse Safety Guard for Chronos Realm 2D
# Chặn các lệnh nguy hiểm (push --force lên main, xóa DB Production) khi chạy automation.
$rawInput = [Console]::In.ReadToEnd()
if ([string]::IsNullOrWhiteSpace($rawInput)) {
    Write-Output '{"decision":"allow"}'
    exit 0
}

try {
    $payload = $rawInput | ConvertFrom-Json
    $cmd = ""
    if ($payload.toolCall -and $payload.toolCall.args -and $payload.toolCall.args.CommandLine) {
        $cmd = [string]$payload.toolCall.args.CommandLine
    }

    $blockedPatterns = @(
        'git\s+push\s+.*(--force|-f).*main',
        'git\s+push\s+origin\s+main\b',
        'DROP\s+DATABASE',
        'rm\s+-rf\s+/',
        'Remove-Item\s+.*-Recurse\s+.*docs'
    )

    foreach ($pattern in $blockedPatterns) {
        if ($cmd -match $pattern) {
            $msg = "SAFETY GUARD BLOCKED: Lenh bi chan boi .agents/hooks.json ($pattern). Can nguoi dung xac nhan thu cong."
            $out = @{
                decision = "deny"
                reason   = $msg
            } | ConvertTo-Json -Compress
            Write-Output $out
            exit 0
        }
    }
} catch {
    # Fail open on parse error to avoid locking normal tools
}

Write-Output '{"decision":"allow"}'
exit 0
