# Skip automation and unsupported Windows terminals.
if ([Console]::IsInputRedirected -or [Console]::IsOutputRedirected -or
    ([Environment]::GetCommandLineArgs() -match '^-(NonInteractive|NonI)$') -or
    ($IsWindows -and -not ($env:WT_SESSION -or $env:TERM_PROGRAM -eq 'WezTerm'))) {
    return
}

Push-Location $PSScriptRoot

try {
    $ErrorActionPreference = 'Stop'
    $PSNativeCommandUseErrorActionPreference = $true

    Import-Module posh-git
    Import-Module PSReadLine

    if ($IsWindows -and $env:ChocolateyInstall) {
        $chocolateyProfile = Join-Path $env:ChocolateyInstall 'helpers/chocolateyProfile.psm1'
        if (Test-Path -LiteralPath $chocolateyProfile) {
            Import-Module $chocolateyProfile
        }
    }

    # Terminal-Icons reads and rewrites shared XML files during import.
    $terminalIconsMutexName = if ($IsWindows) {
        "Local\TerminalIcons.Import.$([System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value)"
    } else {
        # Coordinate imports across separate Unix terminal sessions.
        "Global\TerminalIcons.Import.$([Environment]::UserName)"
    }
    $terminalIconsMutex = [System.Threading.Mutex]::new($false, $terminalIconsMutexName)
    $terminalIconsLockAcquired = $false
    try {
        try {
            $terminalIconsLockAcquired = $terminalIconsMutex.WaitOne([TimeSpan]::FromSeconds(30))
        }
        catch [System.Threading.AbandonedMutexException] {
            $terminalIconsLockAcquired = $true
            throw 'A previous Terminal-Icons import was interrupted. Check the shared theme XML files before retrying.'
        }

        if (-not $terminalIconsLockAcquired) {
            throw 'Timed out after 30 seconds waiting for another Terminal-Icons import.'
        }

        Import-Module -Name Terminal-Icons
    }
    finally {
        try {
            if ($terminalIconsLockAcquired) {
                $terminalIconsMutex.ReleaseMutex()
            }
        }
        finally {
            $terminalIconsMutex.Dispose()
        }
    }

    # See https://github.com/JanDeDobbeleer/oh-my-posh/issues/6535#issuecomment-3077804893
    if ($IsWindows) { $env:OSTYPE = $null }
    oh-my-posh init pwsh --config "OhMyPosh.json" | Invoke-Expression

    # See https://www.hanselman.com/blog/adding-predictive-intellisense-to-my-windows-terminal-powershell-prompt-with-psreadline
    Set-PSReadLineOption -PredictionSource History
    Set-PSReadLineOption -PredictionViewStyle ListView
    Set-PSReadLineOption -EditMode Windows

    # Based on https://github.com/PowerShell/PSReadLine/issues/1778#issuecomment-1184463014
    Set-PSReadLineKeyHandler -Key 'Shift+Delete' -BriefDescription 'RemoveFromHistory' -ScriptBlock {
        $line = $null
        $cursor = $null
        [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState([ref] $line, [ref] $cursor)
        if ([string]::IsNullOrWhiteSpace($line)) { return }

        $historyPath = (Get-PSReadLineOption).HistorySavePath
        $entry = [regex]::Escape(($line -replace '\n', "```n"))
        $history = Get-Content -LiteralPath $historyPath -Raw
        $filteredHistory = $history -creplace "(?m)^$entry\r?\n", ''
        if ($filteredHistory -cne $history) {
            Set-Content -LiteralPath $historyPath -Value $filteredHistory -NoNewline
        }
    }

    # PowerShell parameter completion shim for the dotnet CLI
    Register-ArgumentCompleter -Native -CommandName dotnet -ScriptBlock {
        param($commandName, $wordToComplete, $cursorPosition)
            dotnet complete --position $cursorPosition "$wordToComplete" | ForEach-Object {
               [System.Management.Automation.CompletionResult]::new($_, $_, 'ParameterValue', $_)
            }
    }
}
catch {
    $profileError = $_
    try {
        $logPath = Join-Path ([System.IO.Path]::GetTempPath()) "PowerShell-profile-$PID.log"
        $logEntry = @(
            "Timestamp: $([DateTimeOffset]::Now.ToString('o'))"
            "Process ID: $PID"
            "Script: $($profileError.InvocationInfo.ScriptName)"
            "Line: $($profileError.InvocationInfo.ScriptLineNumber)"
            "Position: $($profileError.InvocationInfo.PositionMessage)"
            "Exception: $($profileError.Exception.ToString())"
            "Error ID: $($profileError.FullyQualifiedErrorId)"
            "Stack trace: $($profileError.ScriptStackTrace)"
            ''
        ) -join [Environment]::NewLine
        Add-Content -LiteralPath $logPath -Value $logEntry -Encoding utf8 -ErrorAction Stop
    }
    catch {
        Write-Warning "Could not write profile error log: $($_.Exception.Message)"
    }
    throw
}
finally {
    Pop-Location
}
