# Windows Master Optimizer

Uniwersalny skrypt PowerShell do szybkiej konfiguracji i optymalizacji Windows 11/10 po reinstalacji systemu (Desktop & Laptop — automatyczna detekcja sprzętu).

## Funkcje
- **Zawsze w pełni angielski Windows** (instalacja `en-US`, ekran logowania i konta systemowe + zachowana klawiatura **Polski Programisty**).
- **Auto-detekcja Desktop vs Laptop** (na laptopie chroni baterię: zachowuje plan zasilania, hibernację i Power Throttling).
- **Debloat** — bezpieczne usuwanie preinstalowanych aplikacji (bez ruszania Microsoft Store, Xbox Gaming Services, Terminala).
- **Optymalizacja wydajności i rejestru** — Game Mode ON, GameDVR OFF, HAGS ON, MMCSS (`Tasks\Games`), `Win32PrioritySeparation = 0x26`, NTFS Cache (≥16 GB RAM), efekty wizualne *Custom* (zatwierdzane przez `SystemParametersInfo`), USB Selective Suspend OFF (AC), `DiagTrack` & `SysMain` (SSD) OFF, zadania telemetrii OFF, oszczędzanie energii Ethernet OFF (`RegistryKeyword`).
- **Prywatność i UX** — Dark Mode, Sticky Keys OFF, Edge w tle OFF, czyszczenie zbędnych autostartów, brak reklam/sugestii/Bing w Start, brak Widgetów, Copilot & Recall OFF, Eksplorator pod power-usera.
- **Sieć i dyski** — szybki DNS Cloudflare IPv4 + IPv6 (z opcją awaryjnego resetu do DHCP), czyszczenie Temp/cache shaderów (DirectX/NVIDIA/AMD), TRIM dla SSD.
- **Interaktywne menu + instalator programów (`winget`)** — wybór programów z listy, biblioteki `VC++ (x64/x86)` i `.NET 8`, `winget upgrade --all` oraz Windows Update.
- **Bezpieczeństwo** — nie wyłącza Memory Integrity (HVCI).

## Uruchomienie
1. Pobierz repozytorium i kliknij dwukrotnie `Run-Master-Optimizer.bat` (automatycznie poprosi o UAC)  
   **albo** uruchom w PowerShell jako Administrator:
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\Windows-Master-Optimizer.ps1
   ```
2. Wybierz tryb w menu startowym (`[1]`–`[5]`).
3. Po zakończeniu uruchom ponownie komputer.
