
$ErrorActionPreference = "Stop"

$project = $PSScriptRoot
$backend = Join-Path $project "backend"
$frontend = Join-Path $project "frontend"

# Check project folders
if (!(Test-Path $backend) -or !(Test-Path $frontend)) {
    Write-Host "Project folders not found!" -ForegroundColor Red
    Read-Host "Press Enter to exit"
    exit
}

# Start MySQL if it is stopped
$services = @(Get-Service -Name "MySQL*" -ErrorAction SilentlyContinue)

$mysql = $services | Where-Object Status -eq "Running" | Select-Object -First 1

if (!$mysql -and $services.Count -gt 0) {
    try {
        Start-Service -Name $services[0].Name
        Write-Host "MySQL started!"
    }
    catch {
        Write-Warning "Could not start MySQL. Start it from Windows Services."
        Read-Host "Press Enter after checking MySQL"
    }
}

# Ask for MySQL password without displaying it
$secure = Read-Host "Enter MySQL root password" -AsSecureString
$ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)

try {
    $env:DB_PASSWORD = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr)
}
finally {
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)
}

$env:EDUSYNAPSE_JWT_SECRET = "this-is-a-long-secret-text-for-edusynapse-project-12345"

# Start backend
Start-Process powershell.exe -WorkingDirectory $backend -ArgumentList @(
    "-NoExit",
    "-Command",
    "mvn spring-boot:run"
)

# Remove credentials from launcher environment
Remove-Item Env:DB_PASSWORD
Remove-Item Env:EDUSYNAPSE_JWT_SECRET

# Start frontend
Start-Process powershell.exe -WorkingDirectory $frontend -ArgumentList @(
    "-NoExit",
    "-Command",
    "npm run dev"
)

# Open application
Start-Sleep -Seconds 5
Start-Process "http://localhost:5173"

Write-Host "EduSynapse startup commands launched!"
