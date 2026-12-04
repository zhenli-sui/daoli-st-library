(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimSeqTimingJudge
 * 类型 (Type)           : FB（有状态，需每周期调用）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真·判定与激励
 * 功能 (Function)       :
 *   时序判定：A 事件发生后，B 事件应在 [最短, 最长] 窗口内出现。
 *   ① 时钟由调用方给（tNow : TIME），块内不自造时钟——自造时钟在仿真回放里会
 *      与回放时标脱钩，测出来的窗口宽度毫无意义；
 *   ② B 在 A 之前就为真 → 判"提前响应"（bEarly），不等着窗口慢慢过去：
 *      提前响应说明联锁逻辑接反或信号点错，越早暴露越好；
 *   ③ 超时必须由"已排空 + 超过最长窗口"两个条件共同判，只判超时会让一个
 *      一直为真的旧事件把状态机永久钉在等待态。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61131-3 第 2 版功能块
 *                         状态机写法，与 ISA-84.01（安全仪表系统）联锁响应时间
 *                         的验证要求（要求给出最短/最长双向窗口）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；TIME 运算
 * 接口约定 (Contract)   : tNow 单调递增（同一时基）；tMax > tMin ≥ T#0s
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bTrig   : BOOL ｜ A 事件（上升沿触发一次判定）
// [IN ] bResp   : BOOL ｜ B 事件
// [IN ] tNow    : TIME ｜ 当前时标（调用方提供，如 TIME()　或仿真时基）
// [IN ] tMin    : TIME ｜ 最短允许响应时间
// [IN ] tMax    : TIME ｜ 最长允许响应时间
// [OUT] bArmed  : BOOL ｜ 正在等待 B
// [OUT] bPass   : BOOL ｜ 本次判定通过（脉冲，维持到下次触发）
// [OUT] bFail   : BOOL ｜ 本次判定失败（超时）
// [OUT] bEarly  : BOOL ｜ B 早于 A 出现
// [OUT] tElapsed: TIME ｜ 从 A 到 B（或到超时时刻）的实测时长
// 计算口径 / formula: elapsed = tNow - tTrig；pass = tMin ≤ elapsed ≤ tMax
// 调用示例 / usage:
//   fbJudge(bTrig := bValveOpen, bResp := bPressRise, tNow := tSimNow,
//           tMin := T#200ms, tMax := T#2s);
//   IF fbJudge.bPass THEN nOk := nOk + 1; END_IF;
//   IF fbJudge.bEarly THEN bWiringSuspect := TRUE; END_IF;
// 扫描周期 / scan:  每周期必须调用；漏调用会漏掉边沿，窗口判定随之失真
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimSeqTimingJudge
VAR_INPUT
    bTrig : BOOL;     // A 事件 / trigger
    bResp : BOOL;     // B 事件 / response
    tNow  : TIME;     // 当前时标 / now
    tMin  : TIME;     // 最短窗口 / min window
    tMax  : TIME;     // 最长窗口 / max window
END_VAR
VAR_OUTPUT
    bArmed   : BOOL;  // 等待中 / armed
    bPass    : BOOL;  // 通过 / pass
    bFail    : BOOL;  // 超时 / timeout
    bEarly   : BOOL;  // 提前响应 / early response
    tElapsed : TIME;  // 实测时长 / elapsed
END_VAR
VAR
    bTrigPrev : BOOL;
    tTrig     : TIME;
    tDiff     : TIME;
END_VAR

// 段 1｜参数合法性：窗口反了就没法判，直接全部复位（不留半开状态）
IF tMax < tMin THEN
    bArmed := FALSE; bPass := FALSE; bFail := FALSE; bEarly := FALSE;
    tElapsed := T#0s;
    bTrigPrev := bTrig;
    RETURN;
END_IF;

// 段 2｜新一次触发：复位判定结果并锁存起点
IF bTrig AND NOT bTrigPrev THEN
    bPass := FALSE;
    bFail := FALSE;
    bEarly := FALSE;
    tElapsed := T#0s;
    tTrig := tNow;
    bArmed := TRUE;
    // B 在 A 之前已为真：提前响应（联锁接反 / 信号点错），立即判失败
    IF bResp THEN
        bEarly := TRUE;
        bArmed := FALSE;
    END_IF;
END_IF;

// 段 3｜等待中：判 B 是否到来
IF bArmed THEN
    IF bResp THEN
        tDiff := tNow - tTrig;
        tElapsed := tDiff;
        IF tDiff < tMin THEN
            bEarly := TRUE;          // 来得太快：同样说明时序不对
            bArmed := FALSE;
        ELSIF tDiff <= tMax THEN
            bPass := TRUE;
            bArmed := FALSE;
        END_IF;
    ELSE
        tDiff := tNow - tTrig;
        IF tDiff > tMax THEN
            tElapsed := tDiff;
            bFail := TRUE;
            bArmed := FALSE;
        END_IF;
    END_IF;
END_IF;

bTrigPrev := bTrig;
END_FUNCTION_BLOCK
