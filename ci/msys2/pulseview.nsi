;;
;; This file is part of the sigrok-util project.
;;
;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation; either version 3 of the License, or
;; (at your option) any later version.
;;
;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.
;;
;; You should have received a copy of the GNU General Public License
;; along with this program; if not, see <http://www.gnu.org/licenses/>.
;;

; Installer for the portable directory made by sigrok-msys2-build.sh.
; makensis -DDIST_DIR=<dir> -DOUTFILE=<installer.exe> -DVERSION=<version> pulseview.nsi

Unicode true
!include "MUI2.nsh"
!include "x64.nsh"

!define REGKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\PulseView"

Name "PulseView"
OutFile "${OUTFILE}"
InstallDir "$PROGRAMFILES64\sigrok\PulseView"
InstallDirRegKey HKLM "Software\sigrok\PulseView" "InstallDir"
RequestExecutionLevel admin
SetCompressor /SOLID lzma

!define MUI_ABORTWARNING
!define MUI_ICON "${DIST_DIR}\pulseview.ico"
!define MUI_UNICON "${DIST_DIR}\pulseview.ico"

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_LICENSE "${DIST_DIR}\COPYING"
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!define MUI_FINISHPAGE_RUN "$INSTDIR\bin\pulseview.exe"
!insertmacro MUI_PAGE_FINISH

!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES

!insertmacro MUI_LANGUAGE "English"

Function .onInit
	${IfNot} ${RunningX64}
		MessageBox MB_OK|MB_ICONSTOP "This build of PulseView needs 64-bit Windows."
		Abort
	${EndIf}
	SetRegView 64
FunctionEnd

Function un.onInit
	SetRegView 64
FunctionEnd

Section "PulseView" SecMain
	SectionIn RO
	; Remove files of a previous version first (decoders may have been removed)
	RMDir /r "$INSTDIR\bin"
	RMDir /r "$INSTDIR\lib"
	RMDir /r "$INSTDIR\share"

	SetOutPath "$INSTDIR"
	File /r "${DIST_DIR}\*.*"

	WriteUninstaller "$INSTDIR\Uninstall.exe"
	WriteRegStr HKLM "Software\sigrok\PulseView" "InstallDir" "$INSTDIR"
	WriteRegStr HKLM "${REGKEY}" "DisplayName" "PulseView"
	WriteRegStr HKLM "${REGKEY}" "DisplayVersion" "${VERSION}"
	WriteRegStr HKLM "${REGKEY}" "Publisher" "sigrok (Royna2544 build)"
	WriteRegStr HKLM "${REGKEY}" "DisplayIcon" "$INSTDIR\bin\pulseview.exe"
	WriteRegStr HKLM "${REGKEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
	WriteRegDWORD HKLM "${REGKEY}" "NoModify" 1
	WriteRegDWORD HKLM "${REGKEY}" "NoRepair" 1

	SetShellVarContext all
	CreateDirectory "$SMPROGRAMS\sigrok"
	CreateShortCut "$SMPROGRAMS\sigrok\PulseView.lnk" "$INSTDIR\bin\pulseview.exe"
	CreateShortCut "$SMPROGRAMS\sigrok\PulseView (Debug log).lnk" "$INSTDIR\bin\pulseview.exe" "-l 5"
	IfFileExists "$INSTDIR\bin\zadig.exe" 0 +2
		CreateShortCut "$SMPROGRAMS\sigrok\Zadig (USB driver setup).lnk" "$INSTDIR\bin\zadig.exe"
	CreateShortCut "$SMPROGRAMS\sigrok\Uninstall PulseView.lnk" "$INSTDIR\Uninstall.exe"
SectionEnd

Section "Uninstall"
	RMDir /r "$INSTDIR\bin"
	RMDir /r "$INSTDIR\lib"
	RMDir /r "$INSTDIR\share"
	Delete "$INSTDIR\COPYING"
	Delete "$INSTDIR\pulseview.ico"
	Delete "$INSTDIR\Uninstall.exe"
	RMDir "$INSTDIR"
	RMDir "$INSTDIR\.."

	SetShellVarContext all
	Delete "$SMPROGRAMS\sigrok\PulseView.lnk"
	Delete "$SMPROGRAMS\sigrok\PulseView (Debug log).lnk"
	Delete "$SMPROGRAMS\sigrok\Zadig (USB driver setup).lnk"
	Delete "$SMPROGRAMS\sigrok\Uninstall PulseView.lnk"
	RMDir "$SMPROGRAMS\sigrok"

	DeleteRegKey HKLM "${REGKEY}"
	DeleteRegKey HKLM "Software\sigrok\PulseView"
	DeleteRegKey /ifempty HKLM "Software\sigrok"
SectionEnd
