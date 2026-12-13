; Rig for Red Windows installer (NSIS 3). Built by windows/build.sh, which passes VERSION, EXE and OUTFILE.
; Installs per user into %LOCALAPPDATA%\Programs\Rig for Red: no administrator prompt.
Unicode true
!include "MUI2.nsh"
!include "WinMessages.nsh"

!define UNINST_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\co.cisu.rigforred"
!define APP_KEY "Software\CISU\Rig for Red"

Name "Rig for Red"
OutFile "${OUTFILE}"
InstallDir "$LOCALAPPDATA\Programs\Rig for Red"
InstallDirRegKey HKCU "${APP_KEY}" "InstallDir"
RequestExecutionLevel user
SetCompressor /SOLID lzma
BrandingText "CISU  ·  cisu.co"
ManifestDPIAware true

VIProductVersion "${VERSION}.0.0"
VIAddVersionKey "ProductName" "Rig for Red"
VIAddVersionKey "CompanyName" "CISU Audio Inc."
VIAddVersionKey "LegalCopyright" "© 2026 CISU Audio Inc. MIT License."
VIAddVersionKey "FileDescription" "Rig for Red installer"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "ProductVersion" "${VERSION}"

!define MUI_ICON "assets\app.ico"
!define MUI_UNICON "assets\app.ico"
!define MUI_WELCOMEFINISHPAGE_BITMAP "assets\welcome.bmp"
!define MUI_WELCOMEPAGE_TITLE "Rig for Red"
!define MUI_WELCOMEPAGE_TEXT "A free utility from CISU.$\r$\n$\r$\nRig for Red puts a red filter over every display from the notification area, so you can keep working at night without blue light.$\r$\n$\r$\nClick the icon or press Ctrl+Alt+Shift+R to turn it on and off. Right-click the icon for the menu.$\r$\n$\r$\ncisu.co  ·  hello@cisu.co"
!define MUI_FINISHPAGE_TITLE "Rig for Red is installed"
!define MUI_FINISHPAGE_TEXT "The icon is in the notification area at the right end of the taskbar. If Windows puts it under the ^ arrow, drag it onto the taskbar to keep it in view."
!define MUI_FINISHPAGE_RUN "$INSTDIR\RigForRed.exe"
!define MUI_FINISHPAGE_RUN_TEXT "Open Rig for Red"
!define MUI_FINISHPAGE_LINK "cisu.co"
!define MUI_FINISHPAGE_LINK_LOCATION "https://cisu.co"

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"

; Quit a running copy (it restores normal colours on exit) so its files can be replaced.
!macro CloseRunningApp
  FindWindow $0 "RigForRedTray"
  StrCmp $0 0 +3
    SendMessage $0 ${WM_CLOSE} 0 0
    Sleep 700
!macroend

Section "Install"
  !insertmacro CloseRunningApp
  SetOutPath "$INSTDIR"
  File "/oname=RigForRed.exe" "${EXE}"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  CreateShortcut "$SMPROGRAMS\Rig for Red.lnk" "$INSTDIR\RigForRed.exe"
  WriteRegStr HKCU "${APP_KEY}" "InstallDir" "$INSTDIR"
  WriteRegStr HKCU "${UNINST_KEY}" "DisplayName" "Rig for Red"
  WriteRegStr HKCU "${UNINST_KEY}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKCU "${UNINST_KEY}" "Publisher" "CISU Audio Inc."
  WriteRegStr HKCU "${UNINST_KEY}" "DisplayIcon" "$INSTDIR\RigForRed.exe"
  WriteRegStr HKCU "${UNINST_KEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${UNINST_KEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
  WriteRegStr HKCU "${UNINST_KEY}" "URLInfoAbout" "https://cisu.co"
  WriteRegStr HKCU "${UNINST_KEY}" "HelpLink" "mailto:hello@cisu.co"
  WriteRegDWORD HKCU "${UNINST_KEY}" "NoModify" 1
  WriteRegDWORD HKCU "${UNINST_KEY}" "NoRepair" 1
  WriteRegDWORD HKCU "${UNINST_KEY}" "EstimatedSize" 400
SectionEnd

Section "Uninstall"
  !insertmacro CloseRunningApp
  Delete "$INSTDIR\RigForRed.exe"
  Delete "$INSTDIR\Uninstall.exe"
  RMDir "$INSTDIR"
  Delete "$SMPROGRAMS\Rig for Red.lnk"
  DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "Rig for Red"
  DeleteRegKey HKCU "${UNINST_KEY}"
  DeleteRegKey HKCU "${APP_KEY}"
  DeleteRegKey /ifempty HKCU "Software\CISU"
SectionEnd
