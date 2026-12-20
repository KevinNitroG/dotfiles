$env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
$env:GIT_TERMINAL_PROMPT = "0"
if (-not $env:YAZI_CONFIG_HOME) {
  $env:YAZI_CONFIG_HOME = Join-Path $env:USERPROFILE ".config\yazi"
}

if (-not (Get-Command "ya" -ErrorAction SilentlyContinue)) {
  Write-Warning "ya not found; install Yazi and run: ya pkg install"
} else {
  & ya pkg install
  if ($LASTEXITCODE -ne 0) {
    Write-Warning "Yazi plugin installation failed; resolve the error and retry: ya pkg install"
    Write-Warning "Existing plugin directories may contain local changes; back them up before moving them aside."
  }
}
