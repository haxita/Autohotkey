#Requires AutoHotkey v2.0
#SingleInstance Force

; ==============================================================================
; 0. 系统权限与按键模式
; ==============================================================================
if not A_IsAdmin {
    try {
        Run "*RunAs `"" A_ScriptFullPath "`""
    }
    ExitApp
}

SendMode "Event"
SetKeyDelay 50, 50

; ==============================================================================
; 1. 核心控制台 (只需修改这里！)
; ==============================================================================
; 【在这里修改你的后摇时间】
; 如果觉得卡顿，改小这个值 (例如 800)；如果觉得按键被吞，改大这个值 (例如 1100)
global Global_Backswing := 275  

; ------------------------------------------------------------------------------
; 自动计算区域 (无需修改，会自动适配上面的数值)
; ------------------------------------------------------------------------------
global CastTime_Holy    := 1100      ; Holy Bolt 读条时间 (固定)

; 技能冷却与持续
global CD_HolyBolt      := 6000
global Dur_Plague       := 12000
global Dur_Rejuv        := 15000

; 动态计算补 DoT 的提前量：
; 逻辑：如果我们动作很慢(后摇长)，我们需要更早地检查DoT是否要结束，
; 否则可能因为卡在后摇里导致 DoT 断了。这里设定为 后摇时间 + 1秒缓冲。
global Refresh_Threshold := Global_Backswing + 1000 

; 状态记录
global LastHolyBolt     := 0
global LastPlague       := 0
global LastRejuv        := 0
global IsRunning        := false

; ==============================================================================
; 2. 快捷键开关
; ==============================================================================
F1::
{
    global IsRunning := !IsRunning
    
    if (IsRunning) {
        ; 重置计时器
        global LastHolyBolt := 0 
        global LastPlague   := 0
        global LastRejuv    := 0
        
        SoundBeep(1000, 200)
        ToolTip(">>> 战斗模式 ON <<<`n当前后摇设定: " Global_Backswing "ms")
        
        OutputDebug("--------------------------------------------------")
        OutputDebug("[System] 脚本启动。")
        OutputDebug("[Config] 当前全局后摇时长: " Global_Backswing " ms")
        OutputDebug("[Config] DoT 将在结束前 " Refresh_Threshold " ms 开始尝试补课。")
        
        SetTimer(CombatLoop, 20) 
    } else {
        SoundBeep(500, 200)
        ToolTip(">>> 停止 <<<")
        OutputDebug("[System] 脚本已停止。")
        SetTimer(CombatLoop, 0)
        Sleep(1000)
        ToolTip("")
    }
}

^Esc::ExitApp

; ==============================================================================
; 3. 核心循环 Logic
; ==============================================================================
CombatLoop()
{
    CurrentTime := A_TickCount

    ; -------------------------------------------------------
    ; 优先级 1: Holy Bolt (读条 + 动态后摇)
    ; -------------------------------------------------------
    if (CurrentTime - LastHolyBolt > CD_HolyBolt)
    {
        OutputDebug("[Action] 释放 Holy Bolt (4)")
        SendEvent "4"
        global LastHolyBolt := CurrentTime
        
        ; 阶段1: 读条 (固定)
        OutputDebug("[Wait] ...读条中 (" CastTime_Holy "ms)...")
        Sleep(CastTime_Holy) 
        
        ; 阶段2: 动态后摇
        OutputDebug("[Wait] ...读条后硬直 (" Global_Backswing "ms)...")
        Sleep(Global_Backswing)
        return
    }

    ; -------------------------------------------------------
    ; 优先级 2: Plague (瞬发 + 动态后摇)
    ; -------------------------------------------------------
    ; 使用动态计算的 Refresh_Threshold 来决定何时补 DoT
    if (CurrentTime - LastPlague > (Dur_Plague - Refresh_Threshold)) 
    {
        OutputDebug("[Action] 释放 Plague (5)")
        SendEvent "5"
        global LastPlague := CurrentTime
        
        OutputDebug("[Wait] ...动作后摇 (" Global_Backswing "ms)...")
        Sleep(Global_Backswing)
        return
    }

    ; -------------------------------------------------------
    ; 优先级 3: Rejuvenation (瞬发 + 动态后摇)
    ; -------------------------------------------------------
    if (CurrentTime - LastRejuv > (Dur_Rejuv - Refresh_Threshold))
    {
        OutputDebug("[Action] 释放 Rejuv (Shift+1)")
        SendEvent "+1"
        global LastRejuv := CurrentTime
        
        OutputDebug("[Wait] ...动作后摇 (" Global_Backswing "ms)...")
        Sleep(Global_Backswing)
        return
    }

    ; -------------------------------------------------------
    ; 优先级 4: Melee (物理 + 动态后摇)
    ; -------------------------------------------------------
    
    static LastLogTime := 0
    ; 动态调整日志频率，防止刷屏
    if (CurrentTime - LastLogTime > Global_Backswing * 2) {
        OutputDebug("[Filler] 释放 Melee (1)")
        LastLogTime := CurrentTime
    }

    SendEvent "1"
    
    ; 平砍后也必须等待定义的后摇时间
    Sleep(Global_Backswing) 
}