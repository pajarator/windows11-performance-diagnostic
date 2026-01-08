# Windows 11 Performance Diagnostic Script
# Run this script in PowerShell as Administrator for best results

Write-Host "=====================================" -ForegroundColor Cyan
Write-Host "Windows 11 Performance Diagnostic" -ForegroundColor Cyan
Write-Host "=====================================" -ForegroundColor Cyan
Write-Host ""

# System Information
Write-Host "[1] SYSTEM INFORMATION" -ForegroundColor Green
Write-Host "-----------------------------------"
$os = Get-CimInstance Win32_OperatingSystem
$computer = Get-CimInstance Win32_ComputerSystem
$cpu = Get-CimInstance Win32_Processor

Write-Host "OS: $($os.Caption) $($os.Version)"
Write-Host "Computer: $($computer.Manufacturer) $($computer.Model)"
Write-Host "Processor: $($cpu.Name)"
Write-Host "Cores: $($cpu.NumberOfCores) | Logical Processors: $($cpu.NumberOfLogicalProcessors)"
Write-Host "RAM: $([math]::Round($computer.TotalPhysicalMemory/1GB, 2)) GB"
Write-Host "Last Boot: $($os.LastBootUpTime)"
$uptime = (Get-Date) - $os.LastBootUpTime
Write-Host "Uptime: $($uptime.Days) days, $($uptime.Hours) hours, $($uptime.Minutes) minutes"
Write-Host ""

# CPU Usage
Write-Host "[2] CPU PERFORMANCE" -ForegroundColor Green
Write-Host "-----------------------------------"
$cpuLoad = Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average
Write-Host "Current CPU Usage: $([math]::Round($cpuLoad.Average, 2))%"

# Top CPU consuming processes
Write-Host "`nTop 10 CPU-consuming processes:"
Get-Process | Sort-Object CPU -Descending | Select-Object -First 10 ProcessName, 
    @{Name="CPU(s)";Expression={$_.CPU.ToString("N2")}},
    @{Name="Memory(MB)";Expression={[math]::Round($_.WorkingSet64/1MB, 2)}} | Format-Table -AutoSize
Write-Host ""

# Memory Usage
Write-Host "[3] MEMORY USAGE" -ForegroundColor Green
Write-Host "-----------------------------------"
$totalRAM = [math]::Round($os.TotalVisibleMemorySize/1MB, 2)
$freeRAM = [math]::Round($os.FreePhysicalMemory/1MB, 2)
$usedRAM = $totalRAM - $freeRAM
$memoryUsagePercent = [math]::Round(($usedRAM/$totalRAM)*100, 2)

Write-Host "Total RAM: $totalRAM GB"
Write-Host "Used RAM: $usedRAM GB ($memoryUsagePercent%)"
Write-Host "Free RAM: $freeRAM GB"

if ($memoryUsagePercent -gt 85) {
    Write-Host "WARNING: Memory usage is high!" -ForegroundColor Red
}

# Top Memory consuming processes
Write-Host "`nTop 10 Memory-consuming processes:"
Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 10 ProcessName,
    @{Name="Memory(MB)";Expression={[math]::Round($_.WorkingSet64/1MB, 2)}},
    @{Name="CPU(s)";Expression={$_.CPU.ToString("N2")}} | Format-Table -AutoSize
Write-Host ""

# Disk Usage
Write-Host "[4] DISK USAGE" -ForegroundColor Green
Write-Host "-----------------------------------"
$disks = Get-CimInstance Win32_LogicalDisk -Filter "DriveType=3"
foreach ($disk in $disks) {
    $freeSpace = [math]::Round($disk.FreeSpace/1GB, 2)
    $totalSpace = [math]::Round($disk.Size/1GB, 2)
    $usedSpace = $totalSpace - $freeSpace
    $percentFree = [math]::Round(($freeSpace/$totalSpace)*100, 2)
    
    Write-Host "Drive $($disk.DeviceID)"
    Write-Host "  Total: $totalSpace GB | Used: $usedSpace GB | Free: $freeSpace GB ($percentFree% free)"
    
    if ($percentFree -lt 10) {
        Write-Host "  WARNING: Low disk space!" -ForegroundColor Red
    } elseif ($percentFree -lt 20) {
        Write-Host "  CAUTION: Disk space getting low" -ForegroundColor Yellow
    }
}
Write-Host ""

# Startup Programs
Write-Host "[5] STARTUP PROGRAMS" -ForegroundColor Green
Write-Host "-----------------------------------"
Write-Host "Programs configured to start with Windows:"
$startupApps = Get-CimInstance Win32_StartupCommand | Select-Object Name, Command, Location
if ($startupApps) {
    $startupApps | Format-Table -AutoSize -Wrap
    Write-Host "Total startup programs: $($startupApps.Count)"
} else {
    Write-Host "No startup programs found (or requires admin privileges)"
}
Write-Host ""

# Windows Services
Write-Host "[6] WINDOWS SERVICES" -ForegroundColor Green
Write-Host "-----------------------------------"
$runningServices = (Get-Service | Where-Object {$_.Status -eq "Running"}).Count
$stoppedServices = (Get-Service | Where-Object {$_.Status -eq "Stopped"}).Count
Write-Host "Running Services: $runningServices"
Write-Host "Stopped Services: $stoppedServices"
Write-Host ""

# Windows Update Status
Write-Host "[7] WINDOWS UPDATE STATUS" -ForegroundColor Green
Write-Host "-----------------------------------"
try {
    $updateSession = New-Object -ComObject Microsoft.Update.Session
    $updateSearcher = $updateSession.CreateUpdateSearcher()
    $pendingUpdates = $updateSearcher.Search("IsInstalled=0 and Type='Software'").Updates.Count
    Write-Host "Pending Updates: $pendingUpdates"
    
    if ($pendingUpdates -gt 0) {
        Write-Host "RECOMMENDATION: Install pending Windows updates" -ForegroundColor Yellow
    }
} catch {
    Write-Host "Unable to check Windows Update status (may require admin privileges)"
}
Write-Host ""

# Network Information
Write-Host "[8] NETWORK STATUS" -ForegroundColor Green
Write-Host "-----------------------------------"
$adapters = Get-NetAdapter | Where-Object {$_.Status -eq "Up"}
foreach ($adapter in $adapters) {
    Write-Host "Adapter: $($adapter.Name) - $($adapter.InterfaceDescription)"
    Write-Host "  Status: $($adapter.Status) | Speed: $($adapter.LinkSpeed)"
}
Write-Host ""

# Disk Performance (requires admin)
Write-Host "[9] DISK PERFORMANCE" -ForegroundColor Green
Write-Host "-----------------------------------"
try {
    $diskPerf = Get-PhysicalDisk
    foreach ($disk in $diskPerf) {
        Write-Host "Disk: $($disk.FriendlyName)"
        Write-Host "  Media Type: $($disk.MediaType) | Health: $($disk.HealthStatus)"
        Write-Host "  Size: $([math]::Round($disk.Size/1GB, 2)) GB"
    }
} catch {
    Write-Host "Unable to retrieve disk performance info (requires admin privileges)"
}
Write-Host ""

# Temperature (if available)
Write-Host "[10] SYSTEM TEMPERATURE" -ForegroundColor Green
Write-Host "-----------------------------------"
try {
    $temp = Get-CimInstance -Namespace "root/wmi" -ClassName MSAcpi_ThermalZoneTemperature
    if ($temp) {
        foreach ($zone in $temp) {
            $celsius = [math]::Round(($zone.CurrentTemperature / 10) - 273.15, 2)
            Write-Host "Temperature Zone: $celsius°C"
            
            if ($celsius -gt 80) {
                Write-Host "  WARNING: High temperature detected!" -ForegroundColor Red
            }
        }
    } else {
        Write-Host "Temperature sensors not available"
    }
} catch {
    Write-Host "Temperature information not available on this system"
}
Write-Host ""

# Performance Recommendations
Write-Host "=====================================" -ForegroundColor Cyan
Write-Host "[RECOMMENDATIONS]" -ForegroundColor Cyan
Write-Host "=====================================" -ForegroundColor Cyan

$recommendations = @()

if ($memoryUsagePercent -gt 85) {
    $recommendations += "• Memory usage is high ($memoryUsagePercent%). Consider closing unused programs or upgrading RAM."
}

foreach ($disk in $disks) {
    $percentFree = [math]::Round(($disk.FreeSpace/$disk.Size)*100, 2)
    if ($percentFree -lt 20) {
        $recommendations += "• Drive $($disk.DeviceID) is low on space ($percentFree% free). Run Disk Cleanup."
    }
}

if ($startupApps -and $startupApps.Count -gt 10) {
    $recommendations += "• You have $($startupApps.Count) startup programs. Disable unnecessary ones in Task Manager."
}

if ($uptime.Days -gt 7) {
    $recommendations += "• System uptime is $($uptime.Days) days. Consider restarting to clear memory and apply updates."
}

if ($recommendations.Count -eq 0) {
    Write-Host "✓ No critical issues detected. System appears to be running well!" -ForegroundColor Green
} else {
    foreach ($rec in $recommendations) {
        Write-Host $rec -ForegroundColor Yellow
    }
}

Write-Host ""
Write-Host "=====================================" -ForegroundColor Cyan
Write-Host "Diagnostic Complete!" -ForegroundColor Cyan
Write-Host "=====================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "To export this report, run:" -ForegroundColor Gray
Write-Host '.\Windows11-Performance-Diagnostic.ps1 | Out-File -FilePath diagnostic-report.txt' -ForegroundColor Gray
