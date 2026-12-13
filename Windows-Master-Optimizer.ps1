<#
.SYNOPSIS
    Windows 11/10 Master Performance Optimizer, English Language Enforcer, Debloater & App Installer
    Dziala zarowno na PC stacjonarnym (Desktop), jak i na laptopie (auto-detekcja).
    Nie wylacza Memory Integrity (HVCI) dla zachowania bezpieczenstwa.

.NOTES
    Uruchom jako Administrator (lub uzyj Run-Master-Optimizer.bat).
    Log z wykonania zapisywany jest obok skryptu w pliku setup_log.txt.
#>

# --- KONFIGURACJA (latwa edycja) ---
$TargetWindowsLang = "en-US"                    # Jezyk systemu (en-US lub en-GB) - klawiatura Polski Programisty zachowana
$KeepPolishKeyboard = $true                     # $true = angielski Windows + polska klawiatura (bez przelaczania Alt+Shift)
$PrimaryDNSv4      = "1.1.1.1"                  # Cloudflare IPv4 (Google: 8.8.8.8)
$SecondaryDNSv4    = "1.0.0.1"                  # Cloudflare IPv4 (Google: 8.8.4.4)
$PrimaryDNSv6      = "2606:4700:4700::1111"     # Cloudflare IPv6 (Google: 2001:4860:4860::8888)
$SecondaryDNSv6    = "2606:4700:4700::1001"     # Cloudflare IPv6 (Google: 2001:4860:4860::8844)

# Katalog aplikacji do wyboru w menu instalatora (latwo dopisac wlasne ID z winget)
$AppCatalog = @(
    @{ Num = 1;  Name = "Google Chrome";          Id = "Google.Chrome" },
    @{ Num = 2;  Name = "Visual Studio Code";     Id = "Microsoft.VisualStudioCode" },
    @{ Num = 3;  Name = "7-Zip";                  Id = "7zip.7zip" },
    @{ Num = 4;  Name = "Git";                    Id = "Git.Git" },
    @{ Num = 5;  Name = "Discord";                Id = "Discord.Discord" },
    @{ Num = 6;  Name = "Steam";                  Id = "Valve.Steam" },
    @{ Num = 7;  Name = "VLC Media Player";       Id = "VideoLAN.VLC" },
    @{ Num = 8;  Name = "Microsoft PowerToys";    Id = "Microsoft.PowerToys" },
    @{ Num = 9;  Name = "Everything (Wyszuk.)";   Id = "voidtools.Everything" },
    @{ Num = 10; Name = "HWiNFO (Monitoring)";    Id = "REALiX.HWiNFO" },
    @{ Num = 11; Name = "Python 3.12";            Id = "Python.Python.3.12" },
    @{ Num = 12; Name = "Node.js LTS";            Id = "OpenJS.NodeJS.LTS" }
)

# --- AUTO-ELEWACJA (UAC) ---
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "Uruchamianie ponownie z uprawnieniami Administratora..." -ForegroundColor Yellow
    Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    exit
}

$ErrorActionPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$ScriptDir = Split-Path -Parent $PSCommandPath

function Write-Section($title) {
    Write-Host "`n============================================================" -ForegroundColor Cyan
    Write-Host "  $title" -ForegroundColor Cyan
    Write-Host "============================================================" -ForegroundColor Cyan
}

function Ensure-WingetPackage($id, $label) {
    $check = winget list --id $id -e --source winget --accept-source-agreements 2>$null
    if ($LASTEXITCODE -eq 0 -and ($check -match [regex]::Escape($id))) {
        Write-Host "[OK] $label jest juz zainstalowane." -ForegroundColor Green
    } else {
        Write-Host "[INSTALACJA] $label ($id)..." -ForegroundColor Yellow
        winget install --id $id -e --source winget --silent --accept-package-agreements --accept-source-agreements
    }
}

function Select-AppsToInstall {
    Write-Host "`n============================================================" -ForegroundColor Cyan
    Write-Host "        WYBOR PROGRAMOW DO ZAINSTALOWANIA (winget)" -ForegroundColor Cyan
    Write-Host "============================================================" -ForegroundColor Cyan
    foreach ($item in $AppCatalog) {
        $numStr = ("{0,2}" -f $item.Num)
        Write-Host "  [$numStr] $($item.Name)" -ForegroundColor White
    }
    Write-Host "------------------------------------------------------------" -ForegroundColor DarkGray
    Write-Host "  Wpisz numery oddzielone przecinkiem lub spacja (np. 1,2,3)" -ForegroundColor Yellow
    Write-Host "  Wpisz 'A' = wszystkie | Enter lub '0' = pomin instalacje" -ForegroundColor DarkGray
    Write-Host "============================================================" -ForegroundColor Cyan

    $inputApps = Read-Host "Twoj wybor"
    if ([string]::IsNullOrWhiteSpace($inputApps) -or $inputApps.Trim() -eq "0") {
        return @()
    }
    if ($inputApps.Trim().ToUpper() -eq "A") {
        return $AppCatalog
    }

    $selected = @()
    $tokens = $inputApps -split '[,\s;]+' | Where-Object { $_ -match '^\d+$' }
    foreach ($tok in $tokens) {
        $num = [int]$tok
        $match = $AppCatalog | Where-Object { $_.Num -eq $num }
        if ($match -and ($selected.Id -notcontains $match.Id)) {
            $selected += $match
        }
    }
    return $selected
}

# --- MENU STARTOWE ---
Clear-Host
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "        WINDOWS MASTER OPTIMIZER & SETUP SCRIPT" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "  [1] Pelny pakiet (EN Windows + Optymalizacja + Apki + Update)" -ForegroundColor Green
Write-Host "  [2] Tylko EN Windows + optymalizacja + debloat + DNS" -ForegroundColor Yellow
Write-Host "  [3] Instalator programow (wybor z listy)" -ForegroundColor Yellow
Write-Host "  [4] Tylko biblioteki (VC++, .NET) + aktualizacje (winget & WU)" -ForegroundColor Yellow
Write-Host "  [5] Reset DNS do DHCP (ratunek dla hotelowego/firmowego Wi-Fi)" -ForegroundColor DarkCyan
Write-Host "  [0] Wyjscie" -ForegroundColor DarkGray
Write-Host "============================================================" -ForegroundColor Cyan

$choice = Read-Host "Wybierz opcje [1-5, domyslnie 1]"
if ([string]::IsNullOrWhiteSpace($choice)) { $choice = "1" }
if ($choice -eq "0") { exit }

if ($choice -eq "5") {
    Write-Section "Reset DNS do DHCP"
    $physAdapters = Get-NetAdapter | Where-Object { $_.Status -eq 'Up' -and $_.InterfaceDescription -notmatch 'Virtual|Hyper-V|VMware|TAP|WireGuard|Tailscale|Bluetooth|Loopback' }
    foreach ($nic in $physAdapters) {
        Set-DnsClientServerAddress -InterfaceIndex $nic.ifIndex -ResetServerAddresses
        Write-Host "[OK] [$($nic.Name)] Przywrocono automatyczny DNS (DHCP)" -ForegroundColor Green
    }
    ipconfig /flushdns | Out-Null
    Pause
    exit
}

$runOptimize  = ($choice -eq "1" -or $choice -eq "2")
$runAppMenu   = ($choice -eq "1" -or $choice -eq "3")
$runUpdates   = ($choice -eq "1" -or $choice -eq "4")

if (-not $runOptimize -and -not $runAppMenu -and -not $runUpdates) {
    Write-Host "Nieprawidlowy wybor. Konczenie..." -ForegroundColor Red
    Pause
    exit
}

# Jesli wybrano menu instalacji apek, zapytaj od razu na starcie (zeby pozniej szlo bezobslugowo)
$selectedApps = @()
if ($runAppMenu) {
    $selectedApps = Select-AppsToInstall
}

Start-Transcript -Path "$ScriptDir\setup_log.txt" -Force | Out-Null

# --- 0. DETEKCJA SPRZETU (DESKTOP vs LAPTOP, RAM, SSD) ---
Write-Section "0. Detekcja sprzetu"
$hasBattery = $null -ne (Get-CimInstance -ClassName Win32_Battery)
$chassisTypes = (Get-CimInstance -ClassName Win32_SystemEnclosure).ChassisTypes
$laptopChassis = @(8, 9, 10, 11, 14, 30, 31, 32)
$isLaptop = $hasBattery -or (($chassisTypes | Where-Object { $laptopChassis -contains $_ }).Count -gt 0)
$ramGB = [math]::Round((Get-CimInstance Win32_OperatingSystem).TotalVisibleMemorySize / 1MB, 1)
$hasSSD = ((Get-PhysicalDisk | Where-Object { $_.MediaType -eq 'SSD' }).Count -gt 0)

$deviceType = if ($isLaptop) { "LAPTOP (tryb oszczedzania baterii zachowany)" } else { "DESKTOP (pelna wydajnosc)" }
Write-Host "Typ urzadzenia : $deviceType" -ForegroundColor Green
Write-Host "Pamiec RAM     : $ramGB GB" -ForegroundColor Green
Write-Host "Dysk SSD       : $hasSSD" -ForegroundColor Green

if ($runOptimize) {

    # --- 1. W PELNI ANGIELSKI WINDOWS (NA POCZATKU) ---
    Write-Section "1. Konfiguracja w pelni angielskiego Windows"
    $currentUI = (Get-UICulture).Name
    $currentOverride = (Get-WinUILanguageOverride).Name
    $effectiveLang = if ($currentOverride) { $currentOverride } else { $currentUI }

    if ($effectiveLang -like "en-*") {
        Write-Host "[OK] Windows jest juz w jezyku angielskim ($effectiveLang)." -ForegroundColor Green
    } else {
        Write-Host "[...] Wykryto jezyk $effectiveLang - instalowanie i ustawianie $TargetWindowsLang..." -ForegroundColor Yellow
        if (Get-Command Install-Language) {
            Install-Language -Language $TargetWindowsLang -CopyToSettings | Out-Null
            Write-Host "[OK] Zainstalowano pakiet jezykowy $TargetWindowsLang" -ForegroundColor Green
        } else {
            Write-Host "[INFO] Brak modulu Install-Language (starszy Windows 10) - wymuszanie ustawien $TargetWindowsLang..." -ForegroundColor Yellow
        }

        Set-WinUILanguageOverride -Language $TargetWindowsLang
        Set-WinSystemLocale -SystemLocale $TargetWindowsLang
        Set-Culture -CultureInfo $TargetWindowsLang

        # Ustaw jeden profil jezykowy (angielski) z klawiatura Polski Programisty (bez przelaczania Alt+Shift)
        $langList = New-WinUserLanguageList -Language $TargetWindowsLang
        if ($KeepPolishKeyboard) {
            $lcidPrefix = if ($TargetWindowsLang -eq "en-GB") { "0809" } else { "0409" }
            $langList[0].InputMethodTips.Clear()
            $langList[0].InputMethodTips.Add("${lcidPrefix}:00000415")
            Write-Host "[OK] Zachowano uklad klawiatury: Polski (Programisty)" -ForegroundColor Green
        }
        Set-WinUserLanguageList -LanguageList $langList -Force

        # Skopiuj angielski do ekranu logowania (Welcome Screen) i nowych kont
        if (Get-Command Copy-UserInternationalSettingsToSystem) {
            Copy-UserInternationalSettingsToSystem -WelcomeScreen $true -NewUser $true
            Write-Host "[OK] Skopiowano jezyk angielski na ekran logowania i konta systemowe" -ForegroundColor Green
        }
        Write-Host "[OK] Windows ustawiony na $TargetWindowsLang (pelna zmiana po restarcie)." -ForegroundColor Green
    }

    # --- 2. USUWANIE BLOATWARE ---
    Write-Section "2. Skanowanie i usuwanie bloatware"
    $bloatApps = @(
        "Microsoft.BingNews",
        "Microsoft.BingWeather",
        "Microsoft.BingFinance",
        "Microsoft.BingSports",
        "Microsoft.BingSearch",
        "Clipchamp.Clipchamp",
        "Microsoft.549981C3F5F10",          # Cortana
        "Microsoft.MicrosoftSolitaireCollection",
        "Microsoft.MicrosoftOfficeHub",
        "Microsoft.People",
        "Microsoft.PowerAutomateDesktop",
        "Microsoft.Todos",
        "Microsoft.WindowsFeedbackHub",
        "Microsoft.GetHelp",
        "Microsoft.Getstarted",
        "Microsoft.MixedReality.Portal",
        "Microsoft.SkypeApp",
        "Microsoft.ZuneMusic",
        "Microsoft.ZuneVideo",
        "Microsoft.YourPhone",
        "Microsoft.OutlookForWindows",
        "Microsoft.Windows.DevHome",
        "Microsoft.Copilot",
        "MicrosoftTeams",
        "MSTeams",
        "Disney.37853FC22B2CE",
        "SpotifyAB.SpotifyMusic",
        "BytedancePte.Ltd.TikTok",
        "Facebook.InstagramBeta",
        "Facebook.Facebook",
        "7EE7776C.LinkedInforWindows",
        "McAfeeWPSSubscription",
        "5A894077.McAfeeSecurity"
    )

    $removedCount = 0
    foreach ($app in $bloatApps) {
        $pkg = Get-AppxPackage -AllUsers -Name $app
        if ($pkg) {
            Write-Host "[USUWANIE] $app" -ForegroundColor Yellow
            $pkg | Remove-AppxPackage -AllUsers
            $removedCount++
        }
        $prov = Get-AppxProvisionedPackage -Online | Where-Object { $_.DisplayName -eq $app }
        if ($prov) {
            $prov | Remove-AppxProvisionedPackage -Online | Out-Null
        }
    }
    if ($removedCount -eq 0) {
        Write-Host "[OK] Nie wykryto zadnego bloatware z listy." -ForegroundColor Green
    } else {
        Write-Host "[OK] Usunieto $removedCount aplikacji bloatware." -ForegroundColor Green
    }

    # --- 3. OPTYMALIZACJA REJESTRU (GRY, UI, GPU, PRYWATNOSC) ---
    Write-Section "3. Optymalizacja rejestru Windows"

    # 3.1 Game Mode ON & GameDVR OFF
    $gbPath = "HKCU:\Software\Microsoft\GameBar"
    if (-not (Test-Path $gbPath)) { New-Item -Path $gbPath -Force | Out-Null }
    Set-ItemProperty -Path $gbPath -Name "AutoGameModeEnabled" -Value 1 -Type DWord
    Set-ItemProperty -Path $gbPath -Name "AllowAutoGameMode" -Value 1 -Type DWord

    $gcsPath = "HKCU:\System\GameConfigStore"
    if (-not (Test-Path $gcsPath)) { New-Item -Path $gcsPath -Force | Out-Null }
    Set-ItemProperty -Path $gcsPath -Name "GameDVR_Enabled" -Value 0 -Type DWord

    $dvrPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR"
    if (-not (Test-Path $dvrPath)) { New-Item -Path $dvrPath -Force | Out-Null }
    Set-ItemProperty -Path $dvrPath -Name "AppCaptureEnabled" -Value 0 -Type DWord
    Write-Host "[OK] Game Mode ON, GameDVR (nagrywanie w tle) OFF" -ForegroundColor Green

    # 3.2 HAGS (Hardware-Accelerated GPU Scheduling)
    $gpuPath = "HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers"
    if (-not (Test-Path $gpuPath)) { New-Item -Path $gpuPath -Force | Out-Null }
    Set-ItemProperty -Path $gpuPath -Name "HwSchMode" -Value 2 -Type DWord
    Write-Host "[OK] HAGS wlaczony (HwSchMode = 2)" -ForegroundColor Green

    # 3.3 MMCSS & Priorytet gier
    $mmcssPath = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile"
    $gamesPath = "$mmcssPath\Tasks\Games"
    Set-ItemProperty -Path $mmcssPath -Name "SystemResponsiveness" -Value 10 -Type DWord
    reg add "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile" /v NetworkThrottlingIndex /t REG_DWORD /d 0xffffffff /f | Out-Null
    Set-ItemProperty -Path $gamesPath -Name "GPU Priority" -Value 8 -Type DWord
    Set-ItemProperty -Path $gamesPath -Name "Priority" -Value 6 -Type DWord
    Set-ItemProperty -Path $gamesPath -Name "Scheduling Category" -Value "High" -Type String
    Set-ItemProperty -Path $gamesPath -Name "SFIO Priority" -Value "High" -Type String
    Write-Host "[OK] MMCSS i Tasks\Games zoptymalizowane" -ForegroundColor Green

    # 3.4 Win32PrioritySeparation (0x26 = 38)
    Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl" -Name "Win32PrioritySeparation" -Value 38 -Type DWord
    Write-Host "[OK] Win32PrioritySeparation = 38 (0x26)" -ForegroundColor Green

    # 3.5 Mysz, Menu, Przezroczystosc, Dark Mode, Sticky Keys, Aplikacje UWP w tle
    Set-ItemProperty -Path "HKCU:\Control Panel\Mouse" -Name "MouseSpeed" -Value "0" -Type String
    Set-ItemProperty -Path "HKCU:\Control Panel\Mouse" -Name "MouseThreshold1" -Value "0" -Type String
    Set-ItemProperty -Path "HKCU:\Control Panel\Mouse" -Name "MouseThreshold2" -Value "0" -Type String
    Set-ItemProperty -Path "HKCU:\Control Panel\Desktop" -Name "MenuShowDelay" -Value "20" -Type String

    $persPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"
    Set-ItemProperty -Path $persPath -Name "EnableTransparency" -Value 0 -Type DWord
    Set-ItemProperty -Path $persPath -Name "AppsUseLightTheme" -Value 0 -Type DWord
    Set-ItemProperty -Path $persPath -Name "SystemUsesLightTheme" -Value 0 -Type DWord

    Set-ItemProperty -Path "HKCU:\Control Panel\Accessibility\StickyKeys" -Name "Flags" -Value "506" -Type String
    Set-ItemProperty -Path "HKCU:\Control Panel\Accessibility\Keyboard Response" -Name "Flags" -Value "122" -Type String
    Set-ItemProperty -Path "HKCU:\Control Panel\Accessibility\ToggleKeys" -Name "Flags" -Value "58" -Type String

    $bgPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications"
    if (-not (Test-Path $bgPath)) { New-Item -Path $bgPath -Force | Out-Null }
    Set-ItemProperty -Path $bgPath -Name "GlobalUserDisabled" -Value 1 -Type DWord
    Write-Host "[OK] Mysz OFF, Menu 20ms, Dark Mode ON, Przezroczystosc OFF, Sticky Keys OFF, UWP w tle OFF" -ForegroundColor Green

    # 3.6 Wylaczenie Microsoft Edge w tle + czyszczenie zbednych autostartow
    $edgePolPath = "HKLM:\SOFTWARE\Policies\Microsoft\Edge"
    if (-not (Test-Path $edgePolPath)) { New-Item -Path $edgePolPath -Force | Out-Null }
    Set-ItemProperty -Path $edgePolPath -Name "StartupBoostEnabled" -Value 0 -Type DWord
    Set-ItemProperty -Path $edgePolPath -Name "BackgroundModeEnabled" -Value 0 -Type DWord

    $unwantedStartupPatterns = @(
        "MicrosoftEdgeAutoLaunch*",
        "OneDrive",
        "Logitech Download Assistant",
        "EADM",
        "Steam",
        "EpicGamesLauncher",
        "Spotify",
        "Discord",
        "Skype*",
        "*Teams*",
        "CCleaner*"
    )
    $removedStartup = @()
    foreach ($runKey in @(
        "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run",
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run"
    )) {
        if (Test-Path $runKey) {
            $props = (Get-ItemProperty -Path $runKey).PSObject.Properties | Where-Object { $_.Name -notmatch '^PS' }
            foreach ($p in $props) {
                foreach ($pat in $unwantedStartupPatterns) {
                    if ($p.Name -like $pat) {
                        Remove-ItemProperty -Path $runKey -Name $p.Name -Force
                        $removedStartup += $p.Name
                        break
                    }
                }
            }
        }
    }
    Write-Host "[OK] Edge StartupBoost/Background OFF | Usuniete autostart: $(if ($removedStartup.Count -gt 0) { $removedStartup -join ', ' } else { 'brak zbednych' })" -ForegroundColor Green

    # 3.7 Efekty wizualne (Custom: brak animacji/cieni, zachowane czcionki/miniatury/zaznaczenie/przeciaganie)
    # + natywne wywolanie SystemParametersInfo (user32.dll), zeby Windows nie cofnal zmian przy restarcie
    $vfxPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects"
    if (-not (Test-Path $vfxPath)) { New-Item -Path $vfxPath -Force | Out-Null }
    Set-ItemProperty -Path $vfxPath -Name "VisualFXSetting" -Value 3 -Type DWord

    $upmBytes = [byte[]](0x90, 0x12, 0x03, 0x80, 0x10, 0x00, 0x00, 0x00)
    Set-ItemProperty -Path "HKCU:\Control Panel\Desktop" -Name "UserPreferencesMask" -Value $upmBytes -Type Binary
    Set-ItemProperty -Path "HKCU:\Control Panel\Desktop" -Name "DragFullWindows" -Value "1" -Type String
    Set-ItemProperty -Path "HKCU:\Control Panel\Desktop" -Name "FontSmoothing" -Value "2" -Type String
    Set-ItemProperty -Path "HKCU:\Control Panel\Desktop\WindowMetrics" -Name "MinAnimate" -Value "0" -Type String

    $advPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
    Set-ItemProperty -Path $advPath -Name "IconsOnly" -Value 0 -Type DWord
    Set-ItemProperty -Path $advPath -Name "ListviewAlphaSelect" -Value 1 -Type DWord
    Set-ItemProperty -Path $advPath -Name "ListviewShadow" -Value 0 -Type DWord
    Set-ItemProperty -Path $advPath -Name "TaskbarAnimations" -Value 0 -Type DWord

    $dwmPath = "HKCU:\Software\Microsoft\Windows\DWM"
    if (-not (Test-Path $dwmPath)) { New-Item -Path $dwmPath -Force | Out-Null }
    Set-ItemProperty -Path $dwmPath -Name "EnableAeroPeek" -Value 0 -Type DWord
    Set-ItemProperty -Path $dwmPath -Name "AlwaysHibernateThumbnails" -Value 0 -Type DWord

    try {
        Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class WinVisualFX {
    [StructLayout(LayoutKind.Sequential)]
    public struct ANIMATIONINFO {
        public uint cbSize;
        public int iMinAnimate;
    }
    [DllImport("user32.dll", SetLastError = true)]
    public static extern bool SystemParametersInfo(uint uiAction, uint uiParam, IntPtr pvParam, uint fWinIni);
    [DllImport("user32.dll", SetLastError = true)]
    public static extern bool SystemParametersInfo(uint uiAction, uint uiParam, ref ANIMATIONINFO pvParam, uint fWinIni);
    public static void Apply() {
        uint SPIF = 0x01 | 0x02; // UPDATEINIFILE | SENDCHANGE
        ANIMATIONINFO anim = new ANIMATIONINFO { cbSize = 8, iMinAnimate = 0 };
        SystemParametersInfo(0x0049, 8, ref anim, SPIF);           // SPI_SETANIMATION = 0
        SystemParametersInfo(0x0025, 1, IntPtr.Zero, SPIF);        // SPI_SETDRAGFULLWINDOWS = 1
        SystemParametersInfo(0x004B, 1, IntPtr.Zero, SPIF);        // SPI_SETFONTSMOOTHING = 1
        SystemParametersInfo(0x1025, 0, IntPtr.Zero, SPIF);        // SPI_SETDROPSHADOW = 0
        SystemParametersInfo(0x1043, 0, IntPtr.Zero, SPIF);        // SPI_SETCLIENTAREAANIMATION = 0
        SystemParametersInfo(0x1003, 0, IntPtr.Zero, SPIF);        // SPI_SETMENUANIMATION = 0
        SystemParametersInfo(0x1005, 0, IntPtr.Zero, SPIF);        // SPI_SETCOMBOBOXANIMATION = 0
        SystemParametersInfo(0x1007, 0, IntPtr.Zero, SPIF);        // SPI_SETLISTBOXSMOOTHSCROLLING = 0
        SystemParametersInfo(0x1017, 0, IntPtr.Zero, SPIF);        // SPI_SETTOOLTIPANIMATION = 0
        SystemParametersInfo(0x1013, 0, IntPtr.Zero, SPIF);        // SPI_SETSELECTIONFADE = 0
        SystemParametersInfo(0x101B, 0, IntPtr.Zero, SPIF);        // SPI_SETCURSORSHADOW = 0
    }
}
"@
        [WinVisualFX]::Apply()
        # Ponowny zapis dokladnej maski na koniec
        Set-ItemProperty -Path "HKCU:\Control Panel\Desktop" -Name "UserPreferencesMask" -Value $upmBytes -Type Binary
    } catch {}
    Write-Host "[OK] Efekty wizualne ustawione i zatwierdzone przez SystemParametersInfo" -ForegroundColor Green

    # 3.8 Eksplorator pod power-usera
    Set-ItemProperty -Path $advPath -Name "HideFileExt" -Value 0 -Type DWord
    Set-ItemProperty -Path $advPath -Name "Hidden" -Value 1 -Type DWord
    Set-ItemProperty -Path $advPath -Name "LaunchTo" -Value 1 -Type DWord
    Set-ItemProperty -Path $advPath -Name "ShowSyncProviderNotifications" -Value 0 -Type DWord
    Write-Host "[OK] Eksplorator: widoczne rozszerzenia, ukryte pliki, start na Ten komputer" -ForegroundColor Green

    # 3.9 Wylaczenie reklam, sugestii Windows i wynikow Bing w Menu Start
    $cdmPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"
    if (Test-Path $cdmPath) {
        foreach ($key in @(
            "ContentDeliveryAllowed", "FeatureManagementEnabled", "OemPreInstalledAppsEnabled",
            "PreInstalledAppsEnabled", "PreInstalledAppsEverEnabled", "SilentInstalledAppsEnabled",
            "SoftLandingEnabled", "SubscribedContent-310093Enabled", "SubscribedContent-338387Enabled",
            "SubscribedContent-338388Enabled", "SubscribedContent-338389Enabled", "SubscribedContent-338393Enabled",
            "SubscribedContent-353694Enabled", "SubscribedContent-353696Enabled", "SystemPaneSuggestionsEnabled",
            "RotatingLockScreenOverlayEnabled"
        )) {
            Set-ItemProperty -Path $cdmPath -Name $key -Value 0 -Type DWord
        }
    }
    $adInfoPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo"
    if (-not (Test-Path $adInfoPath)) { New-Item -Path $adInfoPath -Force | Out-Null }
    Set-ItemProperty -Path $adInfoPath -Name "Enabled" -Value 0 -Type DWord

    $searchPolPath = "HKCU:\Software\Policies\Microsoft\Windows\Explorer"
    if (-not (Test-Path $searchPolPath)) { New-Item -Path $searchPolPath -Force | Out-Null }
    Set-ItemProperty -Path $searchPolPath -Name "DisableSearchBoxSuggestions" -Value 1 -Type DWord

    $searchPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Search"
    if (-not (Test-Path $searchPath)) { New-Item -Path $searchPath -Force | Out-Null }
    Set-ItemProperty -Path $searchPath -Name "BingSearchEnabled" -Value 0 -Type DWord
    Write-Host "[OK] Reklamy, sugestie Windows i wyszukiwanie Bing w Start wylaczone" -ForegroundColor Green

    # 3.10 Wylaczenie Widgetow / Wiadomosci + Copilot + Recall
    Set-ItemProperty -Path $advPath -Name "TaskbarDa" -Value 0 -Type DWord
    $dshPath = "HKLM:\SOFTWARE\Policies\Microsoft\Dsh"
    if (-not (Test-Path $dshPath)) { New-Item -Path $dshPath -Force | Out-Null }
    Set-ItemProperty -Path $dshPath -Name "AllowNewsAndInterests" -Value 0 -Type DWord

    foreach ($copPath in @(
        "HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot",
        "HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot"
    )) {
        if (-not (Test-Path $copPath)) { New-Item -Path $copPath -Force | Out-Null }
        Set-ItemProperty -Path $copPath -Name "TurnOffWindowsCopilot" -Value 1 -Type DWord
    }
    foreach ($aiPath in @(
        "HKCU:\Software\Policies\Microsoft\Windows\WindowsAI",
        "HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI"
    )) {
        if (-not (Test-Path $aiPath)) { New-Item -Path $aiPath -Force | Out-Null }
        Set-ItemProperty -Path $aiPath -Name "DisableAIDataAnalysis" -Value 1 -Type DWord
        Set-ItemProperty -Path $aiPath -Name "TurnOffSavingSnapshots" -Value 1 -Type DWord
    }
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI" -Name "AllowRecallEnablement" -Value 0 -Type DWord
    Write-Host "[OK] Widgety, Windows Copilot i Windows Recall wylaczone" -ForegroundColor Green

    # 3.11 NTFS Memory Usage (tylko przy >= 16 GB RAM)
    if ($ramGB -ge 15) {
        Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem" -Name "NtfsMemoryUsage" -Value 2 -Type DWord
        Write-Host "[OK] NtfsMemoryUsage = 2 (wykryto >= 16 GB RAM)" -ForegroundColor Green
    }

    # 3.12 Ustawienia specyficzne dla DESKTOP (pomijane na laptopie dla ochrony baterii)
    if (-not $isLaptop) {
        $ptPath = "HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling"
        if (-not (Test-Path $ptPath)) { New-Item -Path $ptPath -Force | Out-Null }
        Set-ItemProperty -Path $ptPath -Name "PowerThrottlingOff" -Value 1 -Type DWord
        Write-Host "[OK] [Desktop] PowerThrottlingOff = 1" -ForegroundColor Green

        powercfg /hibernate off | Out-Null
        Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power" -Name "HiberbootEnabled" -Value 0 -Type DWord
        Write-Host "[OK] [Desktop] Hibernacja i Fast Startup wylaczone" -ForegroundColor Green

        $activePlan = (powercfg /getactivescheme) -join " "
        if ($activePlan -notmatch "Atlas|Ultimate|High performance|Wysoka") {
            $allPlans = (powercfg /list) -join "`n"
            $hpGuid = "8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c"
            if ($allPlans -notmatch $hpGuid) {
                $dupOut = (powercfg /duplicatescheme $hpGuid) -join " "
                if ($dupOut -match "([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})") {
                    $hpGuid = $Matches[1]
                }
            }
            powercfg /setactive $hpGuid | Out-Null
            Write-Host "[OK] [Desktop] Ustawiono plan zasilania High Performance ($hpGuid)" -ForegroundColor Green
        } else {
            Write-Host "[INFO] [Desktop] Zachowano obecny wydajny plan zasilania" -ForegroundColor DarkGray
        }
    } else {
        Write-Host "[INFO] [Laptop] Zachowano Power Throttling, Hibernacje i obecny plan zasilania (ochrona baterii)." -ForegroundColor DarkGray
    }

    # 3.13 Wylaczenie USB Selective Suspend na aktywnym planie (zasilanie sieciowe AC)
    powercfg /SETACVALUEINDEX SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0 | Out-Null
    powercfg /SETACTIVE SCHEME_CURRENT | Out-Null
    Write-Host "[OK] USB Selective Suspend wylaczone (zasilanie sieciowe AC)" -ForegroundColor Green

    # --- 4. USLUGI, HARMONOGRAM ZADAN TELEMETRII I SIEC (SZYBKI DNS IPv4+IPv6) ---
    Write-Section "4. Uslugi, Harmonogram Zadan telemetrii i siec"

    $diag = Get-Service -Name "DiagTrack"
    if ($diag) {
        if ($diag.Status -eq 'Running') { Stop-Service -Name "DiagTrack" -Force }
        Set-Service -Name "DiagTrack" -StartupType Disabled
        Write-Host "[OK] Usluga DiagTrack (telemetria) wylaczona" -ForegroundColor Green
    }

    if ($hasSSD) {
        $sysmain = Get-Service -Name "SysMain"
        if ($sysmain) {
            if ($sysmain.Status -eq 'Running') { Stop-Service -Name "SysMain" -Force }
            Set-Service -Name "SysMain" -StartupType Disabled
            Write-Host "[OK] Usluga SysMain wylaczona (wykryto SSD)" -ForegroundColor Green
        }
    }

    $telemetryTasks = @(
        "\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser",
        "\Microsoft\Windows\Application Experience\ProgramDataUpdater",
        "\Microsoft\Windows\Application Experience\StartupAppTask",
        "\Microsoft\Windows\Autochk\Proxy",
        "\Microsoft\Windows\Customer Experience Improvement Program\Consolidator",
        "\Microsoft\Windows\Customer Experience Improvement Program\UsbCeip",
        "\Microsoft\Windows\DiskDiagnostic\Microsoft-Windows-DiskDiagnosticDataCollector",
        "\Microsoft\Windows\Feedback\Siuf\DmClient",
        "\Microsoft\Windows\Feedback\Siuf\DmClientOnScenarioDownload",
        "\Microsoft\Windows\Windows Error Reporting\QueueReporting"
    )
    $disabledTasks = 0
    foreach ($taskFull in $telemetryTasks) {
        $splitIdx = $taskFull.LastIndexOf('\')
        $tPath = $taskFull.Substring(0, $splitIdx + 1)
        $tName = $taskFull.Substring($splitIdx + 1)
        $t = Get-ScheduledTask -TaskPath $tPath -TaskName $tName
        if ($t -and $t.State -ne 'Disabled') {
            Disable-ScheduledTask -TaskPath $tPath -TaskName $tName | Out-Null
            $disabledTasks++
        }
    }
    Write-Host "[OK] Wylaczono $disabledTasks zadan telemetrii w Harmonogramie Zadan" -ForegroundColor Green

    # Wylaczenie oszczedzania energii Ethernet po niezaleznym od jezyka RegistryKeyword (Realtek + Intel, PL + EN)
    $ethAdapters = Get-NetAdapter | Where-Object { $_.Status -eq 'Up' -and $_.InterfaceDescription -notmatch 'Virtual|Wi-Fi|Wireless|Bluetooth|TAP|WireGuard|Tailscale' }
    $nicKeywords = @("*EEE", "*FlowControl", "GreenEthernet", "EnableGreenEthernet", "PowerSavingMode", "GigaLite", "EEELinkAdvertisement")
    foreach ($nic in $ethAdapters) {
        $props = Get-NetAdapterAdvancedProperty -Name $nic.Name
        foreach ($kw in $nicKeywords) {
            $matchProp = $props | Where-Object { $_.RegistryKeyword -eq $kw }
            if ($matchProp -and $matchProp.RegistryValue -ne "0") {
                Set-NetAdapterAdvancedProperty -Name $nic.Name -RegistryKeyword $kw -RegistryValue "0"
                Write-Host "[OK] [$($nic.Name)] Wylaczono: $($matchProp.DisplayName) ($kw)" -ForegroundColor Green
            }
        }
    }

    # Szybki DNS IPv4 + IPv6 (zapobiega wyciekowi DNS po IPv6)
    $physAdapters = Get-NetAdapter | Where-Object { $_.Status -eq 'Up' -and $_.InterfaceDescription -notmatch 'Virtual|Hyper-V|VMware|TAP|WireGuard|Tailscale|Bluetooth|Loopback' }
    foreach ($nic in $physAdapters) {
        Set-DnsClientServerAddress -InterfaceIndex $nic.ifIndex -ServerAddresses ($PrimaryDNSv4, $SecondaryDNSv4, $PrimaryDNSv6, $SecondaryDNSv6)
        Write-Host "[OK] [$($nic.Name)] Ustawiono DNS IPv4/IPv6: $PrimaryDNSv4, $SecondaryDNSv4" -ForegroundColor Green
    }

    # --- 5. CZYSZCZENIE TEMP, CACHE SHADEROW (NVIDIA + AMD + DX), TRIM SSD, DNS ---
    Write-Section "5. Czyszczenie plikow tymczasowych i optymalizacja dyskow"
    $cleanPaths = @(
        $env:TEMP,
        "C:\Windows\Temp",
        "$env:LOCALAPPDATA\D3DSCache",
        "$env:LOCALAPPDATA\NVIDIA\DXCache",
        "$env:LOCALAPPDATA\NVIDIA\GLCache",
        "$env:LOCALAPPDATA\AMD\DxCache",
        "$env:LOCALAPPDATA\AMD\GLCache"
    )
    foreach ($p in $cleanPaths) {
        if (Test-Path $p) {
            Remove-Item -Path "$p\*" -Recurse -Force
        }
    }
    Write-Host "[OK] Wyczyszczono katalogi Temp i cache shaderow (DirectX / NVIDIA / AMD)" -ForegroundColor Green

    $ssdDiskNumbers = @(Get-PhysicalDisk | Where-Object { $_.MediaType -eq 'SSD' } | ForEach-Object { [int]$_.DeviceId })
    if ($ssdDiskNumbers.Count -gt 0) {
        $ssdLetters = @(Get-Partition | Where-Object { ($ssdDiskNumbers -contains [int]$_.DiskNumber) -and $_.DriveLetter } | Select-Object -ExpandProperty DriveLetter -Unique)
        foreach ($letter in $ssdLetters) {
            Optimize-Volume -DriveLetter $letter -ReTrim -Verbose:$false
            Write-Host "[OK] Wykonano TRIM na dysku ${letter}:" -ForegroundColor Green
        }
    }

    ipconfig /flushdns | Out-Null
    Write-Host "[OK] Cache DNS wyczyszczony" -ForegroundColor Green
}

# --- 6. INSTALACJA WYBRANYCH PROGRAMOW Z MENU ---
if ($runAppMenu) {
    Write-Section "6. Instalacja wybranych programow (winget)"
    if ($selectedApps.Count -eq 0) {
        Write-Host "[INFO] Nie wybrano zadnych programow do instalacji - pominieto." -ForegroundColor DarkGray
    } else {
        $wingetCmd = Get-Command winget
        if ($wingetCmd) {
            winget source update --name winget | Out-Null
            foreach ($app in $selectedApps) {
                Ensure-WingetPackage $app.Id $app.Name
            }
        } else {
            Write-Host "[UWAGA] winget nie jest dostepny w tym systemie (zaktualizuj App Installer w Microsoft Store)." -ForegroundColor Red
        }
    }
}

# --- 7. BIBLIOTEKI (VC++, .NET) + AKTUALIZACJE (WINGET & WINDOWS UPDATE) ---
if ($runUpdates) {
    Write-Section "7. Biblioteki (VC++, .NET) i aktualizacje pakietow (winget)"
    $wingetCmd = Get-Command winget
    if ($wingetCmd) {
        winget source update --name winget | Out-Null
        Ensure-WingetPackage "Microsoft.VCRedist.2015+.x64" "Visual C++ 2015-2022 Redistributable (x64)"
        Ensure-WingetPackage "Microsoft.VCRedist.2015+.x86" "Visual C++ 2015-2022 Redistributable (x86)"
        Ensure-WingetPackage "Microsoft.DotNet.DesktopRuntime.8" ".NET 8 Desktop Runtime"

        Write-Host "[...] Sprawdzanie i instalowanie aktualizacji wszystkich aplikacji (winget upgrade --all)..." -ForegroundColor Cyan
        winget upgrade --all --source winget --silent --accept-package-agreements --accept-source-agreements
        Write-Host "[OK] Aktualizacja aplikacji przez winget zakonczona." -ForegroundColor Green
    } else {
        Write-Host "[UWAGA] winget nie jest dostepny w tym systemie." -ForegroundColor Red
    }

    Write-Section "8. Sprawdzanie i instalacja aktualizacji Windows Update"
    try {
        if (-not (Get-Module -ListAvailable -Name PSWindowsUpdate)) {
            Write-Host "[...] Instalowanie modulu PSWindowsUpdate (jednorazowo)..." -ForegroundColor Cyan
            Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force | Out-Null
            Set-PSRepository -Name PSGallery -InstallationPolicy Trusted | Out-Null
            Install-Module -Name PSWindowsUpdate -Force -Confirm:$false | Out-Null
        }
        if (Get-Module -ListAvailable -Name PSWindowsUpdate) {
            Import-Module PSWindowsUpdate
            Write-Host "[...] Wyszukiwanie i instalowanie aktualizacji Windows..." -ForegroundColor Cyan
            Get-WindowsUpdate -Install -AcceptAll -IgnoreReboot | Format-Table -AutoSize
            Write-Host "[OK] Windows Update zakonczony." -ForegroundColor Green
        } else {
            Write-Host "[...] Uruchamianie wbudowanego skanowania Windows Update (UsoClient)..." -ForegroundColor Cyan
            Start-Process "UsoClient.exe" -ArgumentList "StartInteractiveScan" -Wait:$false
            Write-Host "[OK] Zlecono skanowanie i pobieranie aktualizacji w tle." -ForegroundColor Green
        }
    } catch {
        Write-Host "[INFO] Uruchamianie awaryjnego skanowania UsoClient..." -ForegroundColor Yellow
        Start-Process "UsoClient.exe" -ArgumentList "StartInteractiveScan" -Wait:$false
    }
}

Write-Section "ZAKONCZONO"
Write-Host "Pelny log zostal zapisany w: $ScriptDir\setup_log.txt" -ForegroundColor Green
Write-Host "URUCHOM PONOWNIE KOMPUTER, aby wszystkie zmiany (jezyk, rejestr, aktualizacje) weszly w zycie." -ForegroundColor Yellow
Stop-Transcript | Out-Null
Pause
