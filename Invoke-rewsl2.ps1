$__extractedFunctionName = 'rewsl2'
$__extractedCommandName = 'rewsl2'
$__extractedScriptPath = $PSCommandPath
$__extractedArgs = @($args)
if ($__extractedArgs -contains '-SelfTest') {
    [pscustomobject]@{
        Function = $__extractedFunctionName
        Command = $__extractedCommandName
        Script = $__extractedScriptPath
        Exists = [bool](Test-Path -LiteralPath $__extractedScriptPath)
        Mode = 'SelfTest'
    } | ConvertTo-Json -Compress
    return
}

function rewsl2 {
    # Enable WSL feature if not already enabled (fresh Windows 11)
    $wslFeature = Get-WindowsOptionalFeature -Online -FeatureName Microsoft-Windows-Subsystem-Linux -ErrorAction SilentlyContinue
    if ($wslFeature -and $wslFeature.State -ne 'Enabled') {
        Enable-WindowsOptionalFeature -Online -FeatureName VirtualMachinePlatform -NoRestart
        Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Windows-Subsystem-Linux -NoRestart
        Write-Host "WSL features enabled. Rebooting in 10 seconds to continue..." -ForegroundColor Yellow
        Write-Host "After reboot, open PowerShell and run: rewsl2" -ForegroundColor Cyan
        Start-Sleep 10
        Restart-Computer -Force
        return
    }
    # Nuke any existing ubuntu
    wsl --terminate ubuntu
    wsl --unregister ubuntu
    # Install fresh Ubuntu (always, no tar shortcut)
    wsl --install -d Ubuntu --no-launch
    # Write setup script
    $setup = @'
#!/bin/bash
id ubuntu 2>/dev/null || useradd -m -s /bin/bash ubuntu
echo 'ubuntu:123456' | chpasswd
usermod -aG sudo ubuntu
grep -q 'ubuntu ALL=(ALL) NOPASSWD' /etc/sudoers || echo 'ubuntu ALL=(ALL) NOPASSWD:ALL' >> /etc/sudoers
printf '[user]\ndefault=root\n' > /etc/wsl.conf
A=$(cat /mnt/f/backup/linux/wsl/alias.txt 2>/dev/null)
[ -n "$A" ] && echo "$A" >> /root/.bashrc && echo "$A" >> /home/ubuntu/.bashrc
chown ubuntu:ubuntu /home/ubuntu/.bashrc
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get upgrade -y
DEBIAN_FRONTEND=noninteractive apt-get install -y curl wget git vim nano build-essential net-tools unzip zip python3 python3-pip
'@
    $utf8NoBom = New-Object System.Text.UTF8Encoding $false
    [System.IO.File]::WriteAllText('C:\wsl2\setup.sh', $setup.Replace("`r`n", "`n"), $utf8NoBom)
    # Run setup inside fresh Ubuntu
    wsl -d Ubuntu -u root -- bash /mnt/c/wsl2/setup.sh
    # Export configured distro to tar backup
    New-Item -ItemType Directory -Force -Path 'F:\backup\linux\wsl' | Out-Null
    wsl --export Ubuntu 'F:\backup\linux\wsl\ubuntu.tar'
    # Nuke the temp Ubuntu and reimport cleanly into C:\wsl2\ubuntu
    wsl --terminate Ubuntu
    wsl --unregister Ubuntu
    New-Item -ItemType Directory -Force -Path 'C:\wsl2\ubuntu' | Out-Null
    wsl --import ubuntu C:\wsl2\ubuntu 'F:\backup\linux\wsl\ubuntu.tar' --version 2
    ws getdocker
    wsls
}

& $__extractedCommandName @__extractedArgs