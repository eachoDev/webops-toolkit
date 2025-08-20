# C:\Ops\Scripts\Rotate-IISLogs.ps1
param(
  [int]$ZipAfterDays = 30,
  [int]$DeleteAfterDays = 90,
  [string]$IisLogRoot = "C:\inetpub\logs\LogFiles",
  [string]$Log = "C:\Ops\Logs\Rotate-IISLogs.log"
)

Add-Type -AssemblyName System.IO.Compression.FileSystem
$today = (Get-Date).Date

Get-ChildItem $IisLogRoot -Directory | ForEach-Object {
  Get-ChildItem $_.FullName -Filter *.log -File | Where-Object {
    $_.LastWriteTime.Date -lt $today
  } | ForEach-Object {
    $age = (New-TimeSpan -Start $_.LastWriteTime -End $today).Days
    if ($age -ge $DeleteAfterDays) {
      Remove-Item $_.FullName -Force
      "DEL  [$($age)d] $($_.FullName)" | Tee-Object -FilePath $Log -Append | Out-Null
    }
    elseif ($age -ge $ZipAfterDays) {
      $zip = "$($_.DirectoryName)\$([IO.Path]::GetFileNameWithoutExtension($_.Name)).zip"
      if (-not (Test-Path $zip)) {
        $tmp = New-Item -ItemType Directory -Path (Join-Path $env:TEMP ([guid]::NewGuid()))
        Copy-Item $_.FullName -Destination $tmp -Force
        [IO.Compression.ZipFile]::CreateFromDirectory($tmp.FullName, $zip)
        Remove-Item $tmp.FullName -Recurse -Force
      }
      Remove-Item $_.FullName -Force
      "ZIP  [$($age)d] $($_.FullName) -> $(Split-Path $zip -Leaf)" | Tee-Object -FilePath $Log -Append | Out-Null
    }
  }
}