# agent-box on Windows. In an administrator PowerShell:
#
#   irm https://raw.githubusercontent.com/mikitahimpel/agent-box/main/install.ps1 | iex
#
# Sets up what must exist before the Mac can manage Windows over SSH: WSL with the Linux
# install inside it, Tailscale for Windows, and OpenSSH Server with your machines' keys.
# Everything else on Windows (power, .wslconfig, the WSL keepalive and watchdog tasks, apps)
# is the pc-win configuration in the fleet repo, applied from the Mac with `fleet pc-win
# apply`. Safe to rerun; run it again whenever it asks you to reboot or open Ubuntu first.
# Written for Windows PowerShell 5.1.

& {
    $ErrorActionPreference = "Stop"
    $Repo = "mikitahimpel/agent-box"
    $Distro = "Ubuntu"
    $LinuxInstall = "curl -fsSL https://raw.githubusercontent.com/$Repo/main/install.sh | bash"
    $TailscaleExe = Join-Path $env:ProgramFiles "Tailscale\tailscale.exe"
    $SshdConfig = Join-Path $env:ProgramData "ssh\sshd_config"
    $AdminKeys = Join-Path $env:ProgramData "ssh\administrators_authorized_keys"
    $PowerShellExe = Join-Path $env:WINDIR "System32\WindowsPowerShell\v1.0\powershell.exe"
    # Only Tailscale (IPv4 and IPv6) and the home network may reach port 22. fleet's pc-win
    # configuration keeps the same rule; change both together.
    $LanSubnet = "192.168.50.0/24"
    $SshFrom = @("100.64.0.0/10", "fd7a:115c:a1e0::/48", $LanSubnet)
    $SshRule = "agent-box-ssh"
    $SshRuleDescription = "Managed by agent-box. SSH from: $($SshFrom -join ', ')"
    $KeysMark = "# Managed by agent-box."
    $SshdMark = "# Managed by agent-box: keys only."

    function Write-Step($m) { Write-Host "  $m" -ForegroundColor Green }
    function Write-Note($m) { Write-Host "  $m" -ForegroundColor Yellow }

    # Through cmd, so stderr from wsl.exe can't stop the script.
    function Get-WslText([string]$Command) {
        ((cmd /c "wsl.exe -d $Distro -- $Command 2>nul") -join "`n").Trim()
    }

    $identity = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
    if (-not $identity.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        Write-Host "Run this in an administrator PowerShell (right-click PowerShell -> Run as administrator)." -ForegroundColor Red
        return
    }

    # --- WSL and the Linux install -----------------------------------------------------
    cmd /c "wsl.exe -d $Distro -- true >nul 2>&1"
    if ($LASTEXITCODE -ne 0) {
        & wsl.exe --install -d $Distro
        Write-Note "Next: reboot, open Ubuntu from the Start menu once to create your Linux user,"
        Write-Note "then run this same command again."
        return
    }
    $linuxUser = Get-WslText "whoami"
    if (-not $linuxUser -or $linuxUser -eq "root") {
        Write-Note "Next: open Ubuntu from the Start menu once to create your Linux user, then run"
        Write-Note "this same command again."
        return
    }

    Write-Host "Setting up WSL ($Distro, user $linuxUser)"
    $ErrorActionPreference = "Continue"
    & wsl.exe -d $Distro -- bash -lc $LinuxInstall
    # The first Linux run turns systemd on in /etc/wsl.conf, which needs a WSL restart.
    $pid1 = Get-WslText "ps -p 1 -o comm="
    cmd /c "wsl.exe -d $Distro -- grep -q `"systemd *= *true`" /etc/wsl.conf >nul 2>&1"
    if ($LASTEXITCODE -eq 0 -and $pid1 -ne "systemd") {
        Write-Host "Restarting WSL to turn on systemd, then finishing the Linux setup"
        & wsl.exe --shutdown
        & wsl.exe -d $Distro -- bash -lc $LinuxInstall
    }
    $ErrorActionPreference = "Stop"

    # --- Tailscale for Windows ---------------------------------------------------------
    # Its name is the WSL host's plus -win: it reaches Windows when WSL is down.
    $m = [regex]::Match((Get-WslText "cat ~/.config/agent-box/config"), '(?m)^AGENT_HOST=(\S+)')
    $agentHost = $env:COMPUTERNAME.ToLower()
    if ($m.Success) { $agentHost = $m.Groups[1].Value }
    $winHost = "$agentHost-win"

    Write-Host "Windows remote access ($winHost)"
    if (-not (Test-Path $TailscaleExe)) {
        & winget install --id Tailscale.Tailscale --exact --silent --accept-package-agreements --accept-source-agreements
    }
    # Unattended mode keeps Tailscale connected with nobody logged in to Windows.
    $ErrorActionPreference = "Continue"
    $status = (& $TailscaleExe status --json 2>$null | Out-String | ConvertFrom-Json).BackendState
    if ($status -eq "Running") {
        & $TailscaleExe set --unattended --hostname=$winHost
    } else {
        Write-Note "Log in with the link Tailscale prints, with the same account as your other machines."
        & $TailscaleExe up --unattended --hostname=$winHost
    }
    $ErrorActionPreference = "Stop"
    Write-Step "Tailscale as $winHost (turn key expiry off for it in the admin console)"

    # --- OpenSSH Server ----------------------------------------------------------------
    if (-not (Get-Service sshd -ErrorAction SilentlyContinue)) {
        $capability = Get-WindowsCapability -Online -Name "OpenSSH.Server*" | Select-Object -First 1
        Add-WindowsCapability -Online -Name $capability.Name | Out-Null
    }
    Set-Service sshd -StartupType Automatic
    Start-Service sshd

    Remove-NetFirewallRule -Name $SshRule -ErrorAction SilentlyContinue
    New-NetFirewallRule -Name $SshRule -DisplayName "agent-box SSH (Tailscale and local network)" `
        -Description $SshRuleDescription -Direction Inbound -Protocol TCP -LocalPort 22 `
        -RemoteAddress $SshFrom -Action Allow -Profile Any | Out-Null
    # The rule OpenSSH adds when installed allows port 22 from anywhere.
    if (Get-NetFirewallRule -Name "OpenSSH-Server-In-TCP" -ErrorAction SilentlyContinue) {
        Disable-NetFirewallRule -Name "OpenSSH-Server-In-TCP"
    }
    Write-Step "SSH reachable only from Tailscale and $LanSubnet"

    if (-not (Test-Path "HKLM:\SOFTWARE\OpenSSH")) { New-Item -Path "HKLM:\SOFTWARE\OpenSSH" | Out-Null }
    New-ItemProperty -Path "HKLM:\SOFTWARE\OpenSSH" -Name DefaultShell -Value $PowerShellExe `
        -PropertyType String -Force | Out-Null

    # sshd uses the first value it reads, so the managed line goes first. The file stays
    # ASCII: sshd doesn't accept a byte order mark.
    $first = Select-String -Path $SshdConfig -Pattern '^\s*PasswordAuthentication\s+(\S+)' | Select-Object -First 1
    if (-not $first -or $first.Matches[0].Groups[1].Value -ne "no") {
        $lines = @(Get-Content $SshdConfig |
            Where-Object { $_ -notmatch '^\s*PasswordAuthentication\s' -and $_ -ne $SshdMark })
        Copy-Item $SshdConfig "$SshdConfig.bak" -Force
        Set-Content -Path $SshdConfig -Value (@($SshdMark, "PasswordAuthentication no", "") + $lines) -Encoding ASCII
        & (Join-Path $env:WINDIR "System32\OpenSSH\sshd.exe") -t
        if ($LASTEXITCODE -ne 0) {
            Copy-Item "$SshdConfig.bak" $SshdConfig -Force
            throw "sshd -t rejected the new config; the old one is back"
        }
        Restart-Service sshd
    }
    Write-Step "SSH accepts keys only and opens PowerShell"

    # The same keys that push to GitHub: every agent-box machine uploads its own key there.
    # Windows' sshd reads the keys of administrators from administrators_authorized_keys.
    $gitHubUser = Get-WslText "gh api user --jq .login"
    $keys = @()
    if ($gitHubUser) {
        $keys = @((Invoke-WebRequest "https://github.com/$gitHubUser.keys" -UseBasicParsing).Content -split "`n" |
            ForEach-Object { $_.Trim() } | Where-Object { $_ })
    }
    if ($keys.Count -eq 0) {
        Write-Note "No SSH keys yet: log in to gh inside WSL (agent-box install), then run this again."
    } else {
        $text = ""
        if (Test-Path $AdminKeys) { $text = "$(Get-Content $AdminKeys -Raw)" }
        if ($text -and -not $text.StartsWith($KeysMark)) {
            # Someone else's file: add the missing keys, keep the rest.
            $missing = @($keys | Where-Object { -not $text.Contains($_) })
            if ($missing.Count -gt 0) { Add-Content -Path $AdminKeys -Value (@("") + $missing) -Encoding ASCII }
        } else {
            $body = (@("$KeysMark SSH keys of github.com/$gitHubUser, one per machine.") + $keys) -join "`r`n"
            Set-Content -Path $AdminKeys -Value $body -Encoding ASCII
        }
        # sshd ignores this file unless only Administrators and SYSTEM can change it.
        icacls.exe $AdminKeys /inheritance:r /grant "*S-1-5-32-544:F" /grant "*S-1-5-18:F" | Out-Null
        Write-Step "SSH accepts the keys of github.com/$gitHubUser"
    }

    # Clients read this to add '$winHost' with the right Windows user to their SSH config.
    $sh = "mkdir -p ~/.config/agent-box && printf 'WINDOWS_HOST=%s\nWINDOWS_USER=%s\n' '$winHost' '$env:USERNAME' > ~/.config/agent-box/windows"
    & wsl.exe -d $Distro -- sh -c $sh

    Write-Host ""
    Write-Host "Next, on the Mac: agent-box install (adds 'Host $winHost'), then 'fleet pc-win apply'"
    Write-Host "and the password tasks it names (fleet README, 'pc-win')."
}
