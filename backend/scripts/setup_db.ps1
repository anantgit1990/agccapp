# One-time database setup for the loan app: creates the loan_app role and databases with the
# password from backend\.env, then creates the tables. Safe to re-run.
#
# From Command Prompt or PowerShell, in backend\:
#   powershell -ExecutionPolicy Bypass -File scripts\setup_db.ps1

$ErrorActionPreference = 'Stop'
$backend = Split-Path $PSScriptRoot -Parent
$psql = 'C:\Program Files\PostgreSQL\18\bin\psql.exe'
$python = Join-Path $backend '..\.venv\Scripts\python.exe'

if (-not (Test-Path $psql)) { throw "psql not found at $psql" }

$line = (Select-String -Path (Join-Path $backend '.env') -Pattern '^DATABASE_URL=').Line
if ($line -notmatch '//loan_app:([^@]+)@') { throw 'DATABASE_URL in .env must look like postgresql://loan_app:<password>@localhost:5432/loan_app' }
$appPassword = $Matches[1]

Write-Host ''
Write-Host 'Step 1/2: creating the loan_app role and databases.'
Write-Host 'Enter the password of the "postgres" superuser (the one chosen when PostgreSQL was installed).'
& $psql -U postgres -h localhost -v ON_ERROR_STOP=1 -v "app_password=$appPassword" -f (Join-Path $PSScriptRoot 'setup_db.sql')
if ($LASTEXITCODE -ne 0) { throw 'Database setup failed (see the message above).' }

Write-Host ''
Write-Host 'Step 2/2: creating tables.'
Push-Location $backend
try {
    & $python migrate.py
    if ($LASTEXITCODE -ne 0) { throw 'Migration failed (see the message above).' }
} finally {
    Pop-Location
}

Write-Host ''
Write-Host 'Done. Start the backend with:'
Write-Host '  ..\.venv\Scripts\uvicorn app.main:app --host 0.0.0.0 --port 8001 --reload'
