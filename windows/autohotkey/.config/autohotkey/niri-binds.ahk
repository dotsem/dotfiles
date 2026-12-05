; niri spawn-binds for Windows (AutoHotkey v2). WM actions live in LeopardWM.
; # = Win, + = Shift, ^ = Ctrl, ! = Alt. Letters follow the active (AZERTY) layout.
#Requires AutoHotkey v2.0
#SingleInstance Force
A_MenuMaskKey := "vkE8"   ; stop Start from opening after a Win+key combo

Launch(target, args := "") {
    try Run(args = "" ? target : target " " args)
    catch
        TrayTip("Could not start: " target, "niri-binds")
}

#Enter::Launch("alacritty")                       ; terminal
#x::Send("!{Space}")                              ; launcher: PowerToys Run (Alt+Space)
+#x::Launch("ms-actioncenter:controlcenter/")     ; control center (Win 11 quick settings)
#,::Launch("ms-settings:")                        ; settings
#g::Launch("brave")                               ; browser
^#x::Launch("explorer.exe")                       ; file manager
#m::Launch("alacritty", "-e wsl.exe -- btop")    ; btop (runs through the login shell, so nix paths resolve)

; music (niri: playerctl --player=spotify)
#k::Send("{Media_Play_Pause}")
^#k::Send("{Media_Prev}")
+#k::Send("{Media_Next}")

; screenshots (niri: Mod+I / Mod+Shift+I)
#i::Launch("ms-screenclip:")
+#i::Launch("ms-screenclip:")

; Built into Windows already, matching niri:
;   Win+V        clipboard history    (niri: noctalia clipboard)
;   Win+L        lock                 (cannot be rebound)
;   Win+Shift+C  PowerToys Color Picker
