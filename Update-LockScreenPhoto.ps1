[CmdletBinding(DefaultParameterSetName = 'Rotate')]
param(
    [Parameter(Mandatory, ParameterSetName = 'Rotate')]
    [Parameter(Mandatory, ParameterSetName = 'Install')]
    [ValidateNotNullOrEmpty()]
    [string]$ImageFolder,

    [Parameter(Mandatory, ParameterSetName = 'Install')]
    [switch]$Install,

    [Parameter(Mandatory, ParameterSetName = 'Uninstall')]
    [switch]$Uninstall
)

$ErrorActionPreference = 'Stop'
$taskName = 'Windows 11 Lock Screen Wallpaper Changer'

if ($Uninstall) {
    if (Get-ScheduledTask -TaskName $taskName -TaskPath '\' -ErrorAction SilentlyContinue) {
        Unregister-ScheduledTask -TaskName $taskName -TaskPath '\' -Confirm:$false
    }
    return
}

$folder = Get-Item -LiteralPath $ImageFolder
if ($folder -isnot [System.IO.DirectoryInfo]) {
    throw 'ImageFolder must be a filesystem directory.'
}

if ($Install) {
    $userSid = [System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    $powershell = Join-Path $PSHOME 'powershell.exe'
    $folderArgument = Join-Path $folder.FullName '.'
    $arguments = '-NoProfile -NonInteractive -WindowStyle Hidden -File "{0}" -ImageFolder "{1}"' -f $PSCommandPath, $folderArgument
    $xmlCommand = [System.Security.SecurityElement]::Escape($powershell)
    $xmlArguments = [System.Security.SecurityElement]::Escape($arguments)

    $definition = @"
<Task version="1.3" xmlns="http://schemas.microsoft.com/windows/2004/02/mit/task">
  <RegistrationInfo>
    <Description>Choose a different lock screen picture after sign-in or unlock.</Description>
  </RegistrationInfo>
  <Triggers>
    <LogonTrigger><UserId>$userSid</UserId></LogonTrigger>
    <SessionStateChangeTrigger><UserId>$userSid</UserId><StateChange>SessionUnlock</StateChange></SessionStateChangeTrigger>
  </Triggers>
  <Principals>
    <Principal id="User"><UserId>$userSid</UserId><LogonType>InteractiveToken</LogonType><RunLevel>LeastPrivilege</RunLevel></Principal>
  </Principals>
  <Settings>
    <MultipleInstancesPolicy>IgnoreNew</MultipleInstancesPolicy>
    <DisallowStartIfOnBatteries>false</DisallowStartIfOnBatteries>
    <StopIfGoingOnBatteries>false</StopIfGoingOnBatteries>
    <ExecutionTimeLimit>PT1M</ExecutionTimeLimit>
  </Settings>
  <Actions Context="User">
    <Exec><Command>$xmlCommand</Command><Arguments>$xmlArguments</Arguments></Exec>
  </Actions>
</Task>
"@

    Register-ScheduledTask -TaskName $taskName -TaskPath '\' -Xml $definition -Force | Out-Null
    return
}

$lockSettings = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Lock Screen' -ErrorAction SilentlyContinue
$spotlightSettings = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -ErrorAction SilentlyContinue
if ($lockSettings.SlideshowEnabled -eq 1 -or $spotlightSettings.RotatingLockScreenEnabled -eq 1) {
    return
}

Add-Type -AssemblyName System.Runtime.WindowsRuntime
$storageFile = [Windows.Storage.StorageFile,Windows.Storage,ContentType=WindowsRuntime]
$lockScreen = [Windows.System.UserProfile.LockScreen,Windows.System.UserProfile,ContentType=WindowsRuntime]
$current = $lockScreen::OriginalImageFile.LocalPath
$choices = @(Get-ChildItem -LiteralPath $folder.FullName -File | Where-Object {
    $_.Extension -in '.png', '.jpg', '.jpeg', '.bmp' -and $_.FullName -ne $current
})
if ($choices.Count -eq 0) {
    return
}

$next = ($choices | Get-Random).FullName
$methods = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object Name -eq 'AsTask'
$fileTaskMethod = $methods | Where-Object {
    $parameters = $_.GetParameters()
    $_.IsGenericMethod -and $parameters.Length -eq 1 -and
        $parameters[0].ParameterType.Name -like 'IAsyncOperation?1'
} | Select-Object -First 1
$actionTaskMethod = $methods | Where-Object {
    $parameters = $_.GetParameters()
    $parameters.Length -eq 1 -and $parameters[0].ParameterType.Name -eq 'IAsyncAction'
} | Select-Object -First 1

$fileTask = $fileTaskMethod.MakeGenericMethod($storageFile).Invoke($null, @($storageFile::GetFileFromPathAsync($next)))
$file = $fileTask.GetAwaiter().GetResult()
$action = $lockScreen::SetImageFileAsync($file)
$actionTask = $actionTaskMethod.Invoke($null, @($action))
$null = $actionTask.GetAwaiter().GetResult()
