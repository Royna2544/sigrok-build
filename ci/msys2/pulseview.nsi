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
; makensis -DDIST_DIR=<dir> -DOUTFILE=<installer.exe> -DVERSION=<a.b.c.d> -DCOMMENT=<text> pulseview.nsi
;
; This build has its own identity (uninstall key, name, publisher, folders),
; so that it does not replace or get replaced by the official sigrok
; installer, and package managers such as winget do not take it for their
; Sigrok.PulseView package.

Unicode true
!include "MUI2.nsh"
!include "x64.nsh"

!define APPNAME "PulseView (Royna2544 fork)"
!define PUBLISHER "Royna2544"
!define REGKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\PulseView-Royna2544"
!define SETTINGSKEY "Software\Royna2544\PulseView"
!define SMDIR "$SMPROGRAMS\PulseView (Royna2544 fork)"

Name "${APPNAME}"
OutFile "${OUTFILE}"
InstallDir "$PROGRAMFILES64\PulseView-Royna2544"
InstallDirRegKey HKLM "${SETTINGSKEY}" "InstallDir"
VIProductVersion "${VERSION}"
VIAddVersionKey "ProductName" "${APPNAME}"
VIAddVersionKey "CompanyName" "${PUBLISHER}"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "ProductVersion" "${VERSION}"
VIAddVersionKey "FileDescription" "${APPNAME} installer"
VIAddVersionKey "LegalCopyright" "GPL-3.0-or-later"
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
	WriteRegStr HKLM "${SETTINGSKEY}" "InstallDir" "$INSTDIR"
	WriteRegStr HKLM "${REGKEY}" "DisplayName" "${APPNAME}"
	WriteRegStr HKLM "${REGKEY}" "DisplayVersion" "${VERSION}"
	WriteRegStr HKLM "${REGKEY}" "Publisher" "${PUBLISHER}"
	WriteRegStr HKLM "${REGKEY}" "Comments" "${COMMENT}"
	WriteRegStr HKLM "${REGKEY}" "URLInfoAbout" "https://github.com/Royna2544/pulseview"
	WriteRegStr HKLM "${REGKEY}" "InstallLocation" "$INSTDIR"
	WriteRegStr HKLM "${REGKEY}" "DisplayIcon" "$INSTDIR\bin\pulseview.exe"
	WriteRegStr HKLM "${REGKEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
	WriteRegDWORD HKLM "${REGKEY}" "NoModify" 1
	WriteRegDWORD HKLM "${REGKEY}" "NoRepair" 1

	SetShellVarContext all
	CreateDirectory "${SMDIR}"
	CreateShortCut "${SMDIR}\PulseView.lnk" "$INSTDIR\bin\pulseview.exe"
	CreateShortCut "${SMDIR}\PulseView (Debug log).lnk" "$INSTDIR\bin\pulseview.exe" "-l 5"
	IfFileExists "$INSTDIR\bin\zadig.exe" 0 +2
		CreateShortCut "${SMDIR}\Zadig (USB driver setup).lnk" "$INSTDIR\bin\zadig.exe"
	CreateShortCut "${SMDIR}\Uninstall PulseView.lnk" "$INSTDIR\Uninstall.exe"
SectionEnd

Section "Uninstall"
	RMDir /r "$INSTDIR\bin"
	RMDir /r "$INSTDIR\lib"
	RMDir /r "$INSTDIR\share"
	Delete "$INSTDIR\COPYING"
	Delete "$INSTDIR\pulseview.ico"
	Delete "$INSTDIR\Uninstall.exe"
	RMDir "$INSTDIR"

	SetShellVarContext all
	Delete "${SMDIR}\PulseView.lnk"
	Delete "${SMDIR}\PulseView (Debug log).lnk"
	Delete "${SMDIR}\Zadig (USB driver setup).lnk"
	Delete "${SMDIR}\Uninstall PulseView.lnk"
	RMDir "${SMDIR}"

	DeleteRegKey HKLM "${REGKEY}"
	DeleteRegKey HKLM "${SETTINGSKEY}"
	DeleteRegKey /ifempty HKLM "Software\Royna2544"
SectionEnd
