# Windows 11 Performance Diagnostic Script

A comprehensive PowerShell script to diagnose performance issues on Windows 11 computers.

## Features

- System information and specifications
- CPU usage analysis
- Memory usage monitoring
- Disk space and health checks
- Startup programs audit
- Running services overview
- Windows Update status
- Network adapter information
- Performance recommendations

## Usage

1. Download the script
2. Open PowerShell as Administrator
3. Navigate to the script location
4. Run:
```powershell
   Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
   .\Windows11-Performance-Diagnostic.ps1
```

## Export Report

To save the diagnostic report to a file:
```powershell
.\Windows11-Performance-Diagnostic.ps1 | Out-File -FilePath diagnostic-report.txt
```

## Requirements

- Windows 11
- PowerShell 5.1 or later
- Administrator privileges (recommended for full diagnostics)

## License

MIT License
