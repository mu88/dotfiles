$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $true

gh stack --version

$githubRepository = Join-Path $env:LOCAL_DEV_DIR 'GitHub/smoke'
$otherRepository = Join-Path $env:LOCAL_DEV_DIR 'Other/smoke'
git init --quiet $githubRepository
git init --quiet $otherRepository

git -C $githubRepository var GIT_AUTHOR_IDENT | Out-Null
$otherConfig = git -C $otherRepository config --list --name-only
if ($otherConfig -match '^user\.(name|email)$') {
    throw 'The GitHub author identity is active outside the GitHub workspace.'
}

$env:OPENCODE_PASSWORD = [guid]::NewGuid().ToString('N')
$authorization = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes("opencode:$env:OPENCODE_PASSWORD"))
$headers = @{ Authorization = "Basic $authorization" }
$api = 'http://127.0.0.1:4096/api'
$location = '?location%5Bdirectory%5D=' + [Uri]::EscapeDataString($githubRepository)
$server = Start-Process opencode -ArgumentList @('serve', '--hostname', '127.0.0.1', '--port', '4096') `
    -PassThru -RedirectStandardOutput /tmp/opencode-stdout -RedirectStandardError /tmp/opencode-stderr

try {
    $commandRegistered = $false
    $rtkStatus = 'not checked'
    $rtkError = $null
    $lastRequestError = $null
    $deadline = [DateTime]::UtcNow.AddSeconds(60)
    do {
        if ($server.HasExited) { throw "OpenCode exited before becoming ready (exit code $($server.ExitCode))." }
        try {
            if (!$commandRegistered) {
                $endpoint = 'command'
                $commands = Invoke-RestMethod "$api/command$location" -Headers $headers -TimeoutSec 2
                $commandRegistered = $commands.data.name -contains 'mu88-kiss'
            }
            if ($commandRegistered) {
                $endpoint = 'plugin'
                $plugins = Invoke-RestMethod "$api/plugin$location" -Headers $headers -TimeoutSec 10
                $rtk = $plugins.data | Where-Object id -eq 'rtk'
                $rtkStatus = $rtk.state.status ?? 'not listed'
                $rtkError = $rtk.state.error
            }
            $lastRequestError = $null
        } catch {
            $lastRequestError = "/api/${endpoint}: $($_.Exception.Message)"
        }
        if ($commandRegistered -and $rtkStatus -eq 'active') { break }
        Start-Sleep -Milliseconds 250
    } while ([DateTime]::UtcNow -lt $deadline)

    if (!$commandRegistered -or $rtkStatus -ne 'active') {
        $details = @("mu88-kiss registered: $commandRegistered", "RTK status: $rtkStatus", $rtkError, $lastRequestError)
        throw "OpenCode readiness timed out. $($details.Where({ $_ }) -join '; ')"
    }

    $mcp = Invoke-RestMethod "$api/mcp$location" -Headers $headers -TimeoutSec 10
    if (($mcp.data | Where-Object name -eq 'binlog').status.status -ne 'disabled') {
        throw 'Binlog MCP is not disabled.'
    }

    $skills = Invoke-RestMethod "$api/skill$location" -Headers $headers -TimeoutSec 10
    foreach ($skillName in @('gh-stack', 'csharp-expert')) {
        if ($skills.data.name -notcontains $skillName) { throw "The bundled skill '$skillName' was not registered." }
    }

    Write-Host 'OpenCode smoke test passed: GitHub identity, custom commands, RTK, disabled Binlog MCP, and bundled skills.'
} catch {
    Get-Content -LiteralPath /tmp/opencode-stderr -Tail 20 -ErrorAction SilentlyContinue
    throw
} finally {
    if (!$server.HasExited) { Stop-Process -Id $server.Id }
}
