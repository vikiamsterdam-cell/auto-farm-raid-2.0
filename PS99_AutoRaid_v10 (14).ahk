#Requires AutoHotkey v2.0
#SingleInstance Force

; ============================================================
;  PS99 AUTO RAID MACRO v10
; ============================================================

; ---- Discord ----
global WEBHOOK_URL := ""
global DISCORD_SS  := true

; ---- Coords ----
global CORDS := Map(
    "AutoRaid", [296, 531],
    "Lever",    [511, 496],
    "OkayBtn",  [734, 741]
)

; ---- Timing ----
global WALK_DOOR      := 4000
global WALK_BOSS      := 6000
global BOSS_KILL      := 25000
global RAID_DOWNTIME  := 27000
global AUTO_DELAY     := 4000
global LOADING_SCREEN := 4000

; ---- Autoclicker area ----
global CLICK_AREA := Map(
    "x1", 375,
    "x2", 1488
)

; ---- Runtime state ----
global toggle        := false
global paused        := false
global isHeroic      := false
global loopsDone     := 0
global loopStartTime := 0
global sessionStart  := 0
global loopTimings   := []
global maxLoops      := 0

; ============================================================
;  TRAY
; ============================================================
A_TrayMenu.Delete()
A_TrayMenu.Add("▶ Start",  (*) => StartMacro())
A_TrayMenu.Add("■ Stop",   (*) => StopMacro())
A_TrayMenu.Add("⏸ Pause",  (*) => TogglePause())
A_TrayMenu.Add()
A_TrayMenu.Add("📋 Open Log", (*) => Run('notepad.exe "' A_ScriptDir '\PS99_log.txt"'))
A_TrayMenu.Add()
A_TrayMenu.Add("Exit", (*) => (ForceRelease(), ExitApp()))
A_IconTip := "PS99 Auto Raid"

; ============================================================
;  GUI HELPERS
; ============================================================
Section(label, y) {
    global MyGui
    MyGui.SetFont("s8 bold", "Segoe UI")
    MyGui.Add("Text", "x10 y" y " w280 BackgroundTrans c0x888888", label)
    MyGui.SetFont("s9 norm", "Segoe UI")
}

Div(y) {
    global MyGui
    MyGui.Add("Text", "x10 y" y " w280 h1 BackgroundTrans c0x2A2A2A", "")
}

AddCoordRow(label, y, x1, y1) {
    global MyGui
    MyGui.Add("Text", "x10 y" y " w100 BackgroundTrans c0xFFFFFF", label)
    ex := MyGui.Add("Edit", "x115 y" (y-3) " w55 Background0x1A1A1A c0xFFFFFF", x1)
    MyGui.Add("Text", "x174 y" y " w10 BackgroundTrans c0x555555", "/")
    ey := MyGui.Add("Edit", "x184 y" (y-3) " w55 Background0x1A1A1A c0xFFFFFF", y1)
    return [ex, ey]
}

AddTimingRow(label, y, defaultVal) {
    global MyGui
    MyGui.Add("Text", "x10 y" y " w130 BackgroundTrans c0xFFFFFF", label)
    ctrl := MyGui.Add("Edit", "x175 y" (y-3) " w80 Background0x1A1A1A c0xFFFFFF", defaultVal)
    MyGui.Add("UpDown", "Range0-999990", defaultVal)
    ctrl.OnEvent("Change", (*) => SnapTo10(ctrl))
    return ctrl
}

; ============================================================
;  GUI
; ============================================================
global MyGui := Gui("+AlwaysOnTop", "PS99 Auto Raid")
MyGui.BackColor := "0x0D0D0D"

MyGui.SetFont("s12 bold", "Segoe UI")
MyGui.Add("Text", "x10 y14 w280 Center BackgroundTrans c0xFFFFFF", "PS99 AUTO RAID")
MyGui.SetFont("s8 norm", "Segoe UI")
MyGui.Add("Text", "x10 y33 w280 Center BackgroundTrans c0x555555", "v10  —  F5 Start/Stop   F8 Stop   F7 Pause")
Div(48)

; ---- Mode ----
Section("RAID MODE", 56)
global NormalBtn := MyGui.Add("Radio", "x10 y72 c0xFFFFFF Checked", "Normal / HC / NM")
global HeroicBtn := MyGui.Add("Radio", "x175 y72 c0xFFFFFF", "Heroic")
NormalBtn.OnEvent("Click", OnModeChange)
HeroicBtn.OnEvent("Click", OnModeChange)
Div(90)

; ---- Coords ----
Section("CLICK COORDINATES  (x / y)", 98)
ar := AddCoordRow("AutoRaid btn:", 116, CORDS["AutoRaid"][1], CORDS["AutoRaid"][2])
lv := AddCoordRow("Lever btn:",    140, CORDS["Lever"][1],    CORDS["Lever"][2])
ok := AddCoordRow("Okay btn:",     164, CORDS["OkayBtn"][1],  CORDS["OkayBtn"][2])

global ARX := ar[1], ARY := ar[2]
global LVX := lv[1], LVY := lv[2]
global OKX := ok[1], OKY := ok[2]

global LeverRowNote := MyGui.Add("Text", "x10 y140 w280 BackgroundTrans c0x444444", "Lever btn: not used in this mode")
LeverRowNote.Visible := false
Div(182)

; ---- Autoclicker area ----
Section("AUTOCLICKER AREA  (x1 → x2)", 190)
MyGui.Add("Text", "x10 y208 w25 BackgroundTrans c0x888888", "x1:")
global ACX1 := MyGui.Add("Edit", "x30 y205 w60 Background0x1A1A1A c0xFFFFFF", CLICK_AREA["x1"])
MyGui.Add("Text", "x100 y208 w25 BackgroundTrans c0x888888", "x2:")
global ACX2 := MyGui.Add("Edit", "x120 y205 w60 Background0x1A1A1A c0xFFFFFF", CLICK_AREA["x2"])
Div(226)

; ---- Timing ----
Section("TIMING  (▲▼ = ±10ms)", 234)
global WalkDoorEdit := AddTimingRow("Walk to door:",   252, WALK_DOOR)
global WalkBossEdit := AddTimingRow("Walk to boss:",   277, WALK_BOSS)
global BossKillEdit := AddTimingRow("Boss kill time:", 302, BOSS_KILL)
global RaidTimeEdit := AddTimingRow("Raid downtime:",  327, RAID_DOWNTIME)
global LoadEdit     := AddTimingRow("Loading screen:", 352, LOADING_SCREEN)
Div(372)

; ---- Loops ----
Section("LOOPS  (0 = ∞)", 380)
global LoopEdit := MyGui.Add("Edit", "x175 y377 w80 Background0x1A1A1A c0xFFFFFF", "0")
MyGui.Add("UpDown", "Range0-9999", 0)
Div(398)

; ---- Discord ----
Section("DISCORD", 406)
MyGui.Add("Text", "x10 y424 w60 BackgroundTrans c0x888888", "Webhook:")
global WebhookEdit := MyGui.Add("Edit", "x75 y421 w215 Background0x1A1A1A c0xFFFFFF", WEBHOOK_URL)
global SSChk := MyGui.Add("CheckBox", "x10 y446 c0xFFFFFF Checked", "Send screenshots with notifications")
Div(466)

; ---- Profile ----
Section("PROFILE", 474)
MyGui.SetFont("s9 norm", "Segoe UI")
global SaveBtn  := MyGui.Add("Button", "x10  y490 w85 h24", "💾 Save")
global LoadBtn  := MyGui.Add("Button", "x100 y490 w85 h24", "📂 Load")
global ResetBtn := MyGui.Add("Button", "x190 y490 w95 h24", "↺ Defaults")
SaveBtn.OnEvent("Click",  SaveProfile)
LoadBtn.OnEvent("Click",  LoadProfile)
ResetBtn.OnEvent("Click", ResetDefaults)
Div(522)

; ---- Status ----
MyGui.SetFont("s9 norm", "Segoe UI")
global StatusTxt  := MyGui.Add("Text", "x10 y530 w280 BackgroundTrans c0xFFFFFF", "Status: Idle")
global LoopTxt    := MyGui.Add("Text", "x10 y548 w280 BackgroundTrans c0x888888", "Loops done: 0")
global TimerTxt   := MyGui.Add("Text", "x10 y566 w280 BackgroundTrans c0x555555", "Loop time: —")
global SessionTxt := MyGui.Add("Text", "x10 y584 w280 BackgroundTrans c0x444444", "Session: —")
global AvgTxt     := MyGui.Add("Text", "x10 y602 w280 BackgroundTrans c0x444444", "Avg loop: —")
Div(620)

; ---- Buttons ----
MyGui.SetFont("s9 bold", "Segoe UI")
global StartBtn := MyGui.Add("Button", "x10  y628 w85 h30", "▶ START")
global StopBtn  := MyGui.Add("Button", "x100 y628 w85 h30", "■ STOP")
global PauseBtn := MyGui.Add("Button", "x190 y628 w95 h30", "⏸ PAUSE")
MyGui.SetFont("s8 norm", "Segoe UI")
MyGui.Add("Text", "x10 y666 w280 Center BackgroundTrans c0x444444", "Randomized timing  •  Human-like behavior")

StartBtn.OnEvent("Click", StartMacro)
StopBtn.OnEvent("Click",  StopMacro)
PauseBtn.OnEvent("Click", TogglePause)
MyGui.OnEvent("Close", (*) => (ForceRelease(), ExitApp()))
MyGui.Show("w300 h690")

SetTimer(UpdateLoopTimer,   1000)
SetTimer(UpdateSessionTime, 5000)

; ============================================================
;  HOTKEYS
; ============================================================
F5:: {
    global toggle
    if (toggle)
        StopMacro()
    else
        StartMacro()
}
F8:: StopMacro()
F7:: TogglePause()

; ============================================================
;  START / STOP / PAUSE
; ============================================================
StartMacro(*) {
    global toggle, paused, loopsDone, isHeroic, sessionStart
    global WALK_DOOR, WALK_BOSS, BOSS_KILL, RAID_DOWNTIME, LOADING_SCREEN
    global WEBHOOK_URL, DISCORD_SS, maxLoops, loopTimings
    global HeroicBtn, WebhookEdit, SSChk, LoopEdit
    global ARX, ARY, LVX, LVY, OKX, OKY, ACX1, ACX2
    global WalkDoorEdit, WalkBossEdit, BossKillEdit, RaidTimeEdit, LoadEdit
    global CORDS, CLICK_AREA, AUTO_DELAY

    if (toggle)
        return

    toggle       := true
    paused       := false
    loopsDone    := 0
    sessionStart := A_TickCount
    loopTimings  := []

    isHeroic    := (HeroicBtn.Value = 1)
    WEBHOOK_URL := WebhookEdit.Value
    DISCORD_SS  := (SSChk.Value = 1)

    try {
        maxLoops := Integer(LoopEdit.Value)
    } catch {
        maxLoops := 0
    }

    CORDS["AutoRaid"] := [SafeInt(ARX.Value), SafeInt(ARY.Value)]
    CORDS["Lever"]    := [SafeInt(LVX.Value), SafeInt(LVY.Value)]
    CORDS["OkayBtn"]  := [SafeInt(OKX.Value), SafeInt(OKY.Value)]

    CLICK_AREA["x1"] := SafeInt(ACX1.Value)
    CLICK_AREA["x2"] := SafeInt(ACX2.Value)

    WALK_DOOR      := SafeInt(WalkDoorEdit.Value, WALK_DOOR)
    WALK_BOSS      := SafeInt(WalkBossEdit.Value, WALK_BOSS)
    BOSS_KILL      := SafeInt(BossKillEdit.Value, BOSS_KILL)
    RAID_DOWNTIME  := SafeInt(RaidTimeEdit.Value, RAID_DOWNTIME)
    LOADING_SCREEN := SafeInt(LoadEdit.Value,     LOADING_SCREEN)

    label := isHeroic ? " [Heroic]" : ""
    SetStatus("Starting" label "...")
    LogWrite("=== Session started" label " ===")
    DiscordNotify("🟢 Macro started" label)

    clickSpot(CORDS["AutoRaid"], 1000)
    Sleep(AUTO_DELAY)
    Sleep(LOADING_SCREEN)

    while (toggle) {
        if (paused) {
            Sleep(200)
            continue
        }
        if (maxLoops > 0 && loopsDone >= maxLoops) {
            StopMacro()
            break
        }
        SetStatus("Loop " (loopsDone + 1) label "...")
        t1 := A_TickCount
        RunRaidLoop()
        if (!toggle)
            break
        loopsDone++
        loopTimings.Push(A_TickCount - t1)
        LoopTxt.Value := "Loops done: " loopsDone
    }
}

StopMacro(*) {
    global toggle, paused, loopsDone, TimerTxt, PauseBtn
    toggle := false
    paused := false
    ForceRelease()
    SetStatus("Stopped — " loopsDone " loops completed")
    TimerTxt.Value := "Loop time: —"
    PauseBtn.Text  := "⏸ PAUSE"
    LogWrite("=== Session stopped. Loops: " loopsDone " ===")
    DiscordNotify("🔴 Macro stopped — " loopsDone " loops completed")
}

TogglePause(*) {
    global paused, toggle, PauseBtn
    if (!toggle)
        return
    paused := !paused
    if (paused) {
        ForceRelease()
        SetStatus("PAUSED — F7 or ⏸ to resume")
        PauseBtn.Text := "▶ RESUME"
        DiscordNotify("⏸ Macro paused")
    } else {
        SetStatus("Resumed...")
        PauseBtn.Text := "⏸ PAUSE"
        DiscordNotify("▶ Macro resumed")
    }
}

ForceRelease() {
    Send("{w up}{a up}{s up}{d up}{e up}{Space up}{LButton up}{RButton up}")
}

; ============================================================
;  MAIN RAID LOOP
; ============================================================
RunRaidLoop() {
    global loopStartTime, toggle, paused, isHeroic, loopsDone
    global RAID_DOWNTIME, WALK_DOOR, WALK_BOSS, BOSS_KILL, AUTO_DELAY, LOADING_SCREEN
    global CORDS, CLICK_AREA

    loopStartTime := A_TickCount
    Sleep(500)

    startTime := A_TickCount
    while (A_TickCount - startTime < RAID_DOWNTIME) {
        if (!toggle)
            return
        while (paused)
            Sleep(200)
        SmoothClick(CLICK_AREA["x1"], 0, CLICK_AREA["x2"], 0)
    }

    clickSpot(CORDS["AutoRaid"], 1000)

    if (isHeroic)
        clickSpot(CORDS["Lever"], 1000)

    Send("{d down}")
    Sleep(WALK_DOOR + Random(-200, 200))
    Send("{d up}")
    Sleep(500)

    Send("{e}")
    Sleep(800)
    clickSpot(CORDS["OkayBtn"], 1000)

    Send("{d down}")
    Sleep(WALK_BOSS + Random(-200, 200))
    Send("{d up}")
    Sleep(500)

    Sleep(BOSS_KILL + Random(-500, 500))

    clickSpot(CORDS["AutoRaid"], 0)
    Sleep(AUTO_DELAY)
    Sleep(LOADING_SCREEN)

    LogWrite("Loop " (loopsDone + 1) " completed in " Round((A_TickCount - loopStartTime) / 1000, 1) "s")
}

; ============================================================
;  DISCORD
; ============================================================
DiscordNotify(msg) {
    global WEBHOOK_URL
    if (WEBHOOK_URL = "")
        return
    try {
        payload := '{"username":"PS99 Macro","content":"' EscapeJson(msg) '"}'
        whr := ComObject("WinHttp.WinHttpRequest.5.1")
        whr.Open("POST", WEBHOOK_URL, false)
        whr.SetRequestHeader("Content-Type", "application/json")
        whr.Send(payload)
    } catch {
        LogWrite("WARNING: Discord notification failed")
    }
}

EscapeJson(str) {
    str := StrReplace(str, "\",  "\\")
    str := StrReplace(str, '"',  '\"')
    str := StrReplace(str, "`n", "\n")
    str := StrReplace(str, "`r", "\r")
    return str
}

; ============================================================
;  LOGGING
; ============================================================
LogWrite(msg) {
    FileAppend("[" FormatTime(, "yyyy-MM-dd HH:mm:ss") "] " msg "`n", A_ScriptDir "\PS99_log.txt")
}

; ============================================================
;  PROFILE SAVE / LOAD
; ============================================================
SaveProfile(*) {
    global ARX, ARY, LVX, LVY, OKX, OKY, ACX1, ACX2
    global WalkDoorEdit, WalkBossEdit, BossKillEdit, RaidTimeEdit, LoadEdit, LoopEdit
    global HeroicBtn, WebhookEdit

    path := FileSelect("S", A_ScriptDir, "Save Profile", "INI Files (*.ini)")
    if (path = "")
        return

    IniWrite(ARX.Value,          path, "Coords", "AutoRaidX")
    IniWrite(ARY.Value,          path, "Coords", "AutoRaidY")
    IniWrite(LVX.Value,          path, "Coords", "LeverX")
    IniWrite(LVY.Value,          path, "Coords", "LeverY")
    IniWrite(OKX.Value,          path, "Coords", "OkayX")
    IniWrite(OKY.Value,          path, "Coords", "OkayY")
    IniWrite(ACX1.Value,         path, "Area",   "x1")
    IniWrite(ACX2.Value,         path, "Area",   "x2")
    IniWrite(WalkDoorEdit.Value, path, "Timing", "WalkDoor")
    IniWrite(WalkBossEdit.Value, path, "Timing", "WalkBoss")
    IniWrite(BossKillEdit.Value, path, "Timing", "BossKill")
    IniWrite(RaidTimeEdit.Value, path, "Timing", "RaidTime")
    IniWrite(LoadEdit.Value,     path, "Timing", "Loading")
    IniWrite(LoopEdit.Value,     path, "Options","Loops")
    IniWrite(HeroicBtn.Value,    path, "Options","Heroic")
    IniWrite(WebhookEdit.Value,  path, "Discord","Webhook")

    SetStatus("Profile saved")
}

LoadProfile(*) {
    global ARX, ARY, LVX, LVY, OKX, OKY, ACX1, ACX2
    global WalkDoorEdit, WalkBossEdit, BossKillEdit, RaidTimeEdit, LoadEdit, LoopEdit
    global HeroicBtn, NormalBtn, WebhookEdit

    path := FileSelect(, A_ScriptDir, "Load Profile", "INI Files (*.ini)")
    if (path = "")
        return

    ARX.Value          := IniRead(path, "Coords", "AutoRaidX", ARX.Value)
    ARY.Value          := IniRead(path, "Coords", "AutoRaidY", ARY.Value)
    LVX.Value          := IniRead(path, "Coords", "LeverX",    LVX.Value)
    LVY.Value          := IniRead(path, "Coords", "LeverY",    LVY.Value)
    OKX.Value          := IniRead(path, "Coords", "OkayX",     OKX.Value)
    OKY.Value          := IniRead(path, "Coords", "OkayY",     OKY.Value)
    ACX1.Value         := IniRead(path, "Area",   "x1",        ACX1.Value)
    ACX2.Value         := IniRead(path, "Area",   "x2",        ACX2.Value)
    WalkDoorEdit.Value := IniRead(path, "Timing", "WalkDoor",  WalkDoorEdit.Value)
    WalkBossEdit.Value := IniRead(path, "Timing", "WalkBoss",  WalkBossEdit.Value)
    BossKillEdit.Value := IniRead(path, "Timing", "BossKill",  BossKillEdit.Value)
    RaidTimeEdit.Value := IniRead(path, "Timing", "RaidTime",  RaidTimeEdit.Value)
    LoadEdit.Value     := IniRead(path, "Timing", "Loading",   LoadEdit.Value)
    LoopEdit.Value     := IniRead(path, "Options","Loops",     LoopEdit.Value)
    WebhookEdit.Value  := IniRead(path, "Discord","Webhook",   WebhookEdit.Value)

    if (IniRead(path, "Options", "Heroic", "0") = "1") {
        HeroicBtn.Value := 1
        NormalBtn.Value := 0
    } else {
        HeroicBtn.Value := 0
        NormalBtn.Value := 1
    }
    OnModeChange()
    SetStatus("Profile loaded")
}

ResetDefaults(*) {
    global ARX, ARY, LVX, LVY, OKX, OKY, ACX1, ACX2
    global WalkDoorEdit, WalkBossEdit, BossKillEdit, RaidTimeEdit, LoadEdit, LoopEdit
    global HeroicBtn, NormalBtn

    ARX.Value  := 296,  ARY.Value  := 531
    LVX.Value  := 511,  LVY.Value  := 496
    OKX.Value  := 734,  OKY.Value  := 741
    ACX1.Value := 375,  ACX2.Value := 1488

    WalkDoorEdit.Value := 4000
    WalkBossEdit.Value := 6000
    BossKillEdit.Value := 25000
    RaidTimeEdit.Value := 27000
    LoadEdit.Value     := 4000
    LoopEdit.Value     := 0

    HeroicBtn.Value := 0
    NormalBtn.Value := 1
    OnModeChange()
    SetStatus("Defaults restored")
}

; ============================================================
;  UTILS
; ============================================================

; Smooth move to coords then click
clickSpot(coords, wait) {
    SmoothMove(coords[1], coords[2])
    Click(coords[1], coords[2])
    Sleep(wait)
}

clickSpotPos(x, y, wait) {
    SmoothMove(x, y)
    Click(x, y)
    Sleep(wait)
}

; Ease in-out smooth move at medium speed (~200ms)
SmoothMove(targetX, targetY) {
    MouseGetPos(&startX, &startY)
    steps := 25
    loop steps {
        t    := A_Index / steps
        ease := t < 0.5 ? 2 * t * t : -1 + (4 - 2 * t) * t
        MouseMove(Round(startX + (targetX - startX) * ease), Round(startY + (targetY - startY) * ease), 0)
        Sleep(8)
    }
}

; Fast horizontal sweep between x1 and x2 at Y=507, clicking every step at 1ms
SmoothClick(x1, y1, x2, y2) {
    static direction := 1
    static currentX  := -1
    static fixedY    := 507

    if (currentX = -1)
        currentX := x1

    targetX := (direction = 1) ? x2 : x1
    steps   := 10

    loop steps {
        t     := A_Index / steps
        ease  := t < 0.5 ? 2 * t * t : -1 + (4 - 2 * t) * t
        moveX := Round(currentX + (targetX - currentX) * ease)
        MouseMove(moveX, fixedY, 0)
        Click(moveX, fixedY)
        Sleep(1)
    }

    currentX  := targetX
    direction := (direction = 1) ? 2 : 1
}

SafeInt(val, defaultVal := 0) {
    try {
        return Integer(val)
    } catch {
        return defaultVal
    }
}

; ============================================================
;  STATUS / TIMER HELPERS
; ============================================================
SetStatus(msg) {
    global StatusTxt
    StatusTxt.Value := "Status: " msg
}

UpdateLoopTimer(*) {
    global loopStartTime, toggle, paused, TimerTxt, loopTimings, AvgTxt
    if (!toggle || paused || loopStartTime = 0)
        return
    elapsed := Round((A_TickCount - loopStartTime) / 1000, 1)
    TimerTxt.Value := "Loop time: " elapsed "s"
    if (loopTimings.Length > 0) {
        total := 0
        for t in loopTimings
            total += t
        AvgTxt.Value := "Avg loop: " Round((total / loopTimings.Length) / 1000, 1) "s"
    }
}

UpdateSessionTime(*) {
    global sessionStart, toggle, SessionTxt
    if (!toggle)
        return
    elapsed := (A_TickCount - sessionStart) // 1000
    SessionTxt.Value := "Session: " Format("{:02d}:{:02d}:{:02d}", elapsed // 3600, Mod(elapsed // 60, 60), Mod(elapsed, 60))
}

OnModeChange(*) {
    global isHeroic, HeroicBtn, LeverRowNote, LVX, LVY
    isHeroic := (HeroicBtn.Value = 1)
    LeverRowNote.Visible := !isHeroic
    LVX.Enabled := isHeroic
    LVY.Enabled := isHeroic
}

SnapTo10(ctrl) {
    try {
        val := Integer(ctrl.Value)
        snapped := Round(val / 10) * 10
        if (val != snapped)
            ctrl.Value := snapped
    } catch {
    }
}
