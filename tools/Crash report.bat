@echo off
cd /d "%~dp0"
echo Collecting the crash details for Claude...
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
 "$o=@();" ^
 "$o+='=== Crashes (Application Error / WER) ===';" ^
 "$o+=Get-WinEvent -FilterHashtable @{LogName='Application';Id=1000,1001,1005,1026;StartTime=(Get-Date).AddHours(-3)} -ErrorAction SilentlyContinue | Where-Object {$_.Message -match 'quraish'} | Select-Object -First 6 | ForEach-Object { '--- ' + $_.TimeCreated + ' id ' + $_.Id; $_.Message };" ^
 "$o+='=== Graphics ===';" ^
 "$o+=Get-CimInstance Win32_VideoController | ForEach-Object { $_.Name + ' | driver ' + $_.DriverVersion + ' | ' + $_.CurrentHorizontalResolution + 'x' + $_.CurrentVerticalResolution + ' ' + $_.CurrentBitsPerPixel + 'bit' };" ^
 "$o+='=== Windows ===';" ^
 "$o+=(Get-CimInstance Win32_OperatingSystem | ForEach-Object { $_.Caption + ' ' + $_.Version + ' ' + $_.OSArchitecture });" ^
 "$o+='=== CPU / RAM ===';" ^
 "$o+=(Get-CimInstance Win32_Processor | ForEach-Object { $_.Name + ' cores ' + $_.NumberOfLogicalProcessors });" ^
 "$o+=[math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory/1GB,1).ToString() + ' GB RAM';" ^
 "$o | Out-File -Encoding utf8 crash.txt"
echo Done. Go back to Claude and say "done".
pause
