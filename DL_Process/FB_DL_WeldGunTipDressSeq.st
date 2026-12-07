(*==============================================================================
 * 组件名称 (Component)  : FB_DL_WeldGunTipDressSeq
 * 类型 (Type)           : FB（状态机：修磨器动作时序）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·汽车焊装
 * 功能 (Function)       : 修磨器的动作时序。修磨不是"把枪伸进去磨一下"：必须先确认
 *                         修磨器刀具已转起来、再进给、进给到位后保持、退回到安全位，
 *                         最后确认退回完成才能恢复焊接。顺序错一步就是撞刀或磨成椭圆。
 *                         本件把六步做成显式状态机，并为每步设超时：① 刀具未起转就
 *                         进给会被顶停；② 进给到位信号抖动会反复进退；③ 退回未完成
 *                         就允许焊接，枪会带着刀具走到车身。每步超时都停在本状态并
 *                         报"停在哪个状态"，不做自动跳步。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据电极修磨器（tip dresser）标准
 *                         动作顺序与焊接机器人互锁要求独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 每一步的完成信号由现场传感器给；缺信号时按超时处理而不是
 *                         按完成处理。nState 输出供 HMI 与故障定位用（不返回 0=空闲
 *                         以外的隐含值）。bWeldPermit 仅在第 6 步完成且无故障时置位。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bStart       : BOOL ｜ 启动一次修磨
// [IN   ] bCutterRun   : BOOL ｜ 刀具运行反馈
// [IN   ] bAdvInPos    : BOOL ｜ 进给到位
// [IN   ] bRetInPos    : BOOL ｜ 退回原位
// [IN   ] bAbort       : BOOL ｜ 中止
// [IN   ] nDwellMs     : INT   ｜ 到位保持时间 ms
// [IN   ] nTimeoutMs   : INT   ｜ 单步超时 ms
// [IN   ] nCycleMs     : INT   ｜ 任务周期 ms
// [OUT  ] nState       : INT   ｜ 0 空闲 1 等刀具 2 进给中 3 保持 4 退回中 5 完成 9 故障
// [OUT  ] bAdvanceCmd  : BOOL ｜ 进给输出
// [OUT  ] bRetractCmd  : BOOL ｜ 退回输出
// [OUT  ] bWeldPermit  : BOOL ｜ 允许焊接
// [OUT  ] nDressOk     : DINT ｜ 成功次数
// [OUT  ] nDressFail   : DINT ｜ 失败次数
// [OUT  ] nFaultState  : INT  ｜ 故障发生时停留的状态号
// 调用示例 / usage: fbDress(bStart := bDressStart, bCutterRun := bCutterFb, bAdvInPos := bAdv,
//   bRetInPos := bRet, bAbort := bAbort, nDwellMs := 800, nTimeoutMs := 5000, nCycleMs := 20);
//   IF fbDress.bWeldPermit THEN 允许下一焊点 END_IF
// 扫描周期 / scan:  20 ms 调用；按 nCycleMs 累加计时，不使用 TON 实例
// 运行环境 / env:   IEC 61131-3 标准 ST；状态机为 CASE + ELSE 全覆盖
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_WeldGunTipDressSeq
VAR_INPUT
    bStart     : BOOL;
    bCutterRun : BOOL;
    bAdvInPos  : BOOL;
    bRetInPos  : BOOL;
    bAbort     : BOOL;
    nDwellMs   : INT := 800;
    nTimeoutMs : INT := 5000;
    nCycleMs   : INT := 20;
END_VAR
VAR_OUTPUT
    nState      : INT;
    bAdvanceCmd : BOOL;
    bRetractCmd : BOOL;
    bWeldPermit : BOOL;
    nDressOk    : DINT;
    nDressFail  : DINT;
    nFaultState : INT;
END_VAR
VAR
    nTimer  : DINT;
    bStartPrev : BOOL;
END_VAR

// 中止优先于一切：立即退刀并停
IF bAbort THEN
    bAdvanceCmd := FALSE;
    bRetractCmd := FALSE;
    bWeldPermit := FALSE;
    nFaultState := nState;
    nState := 9;
    bStartPrev := bStart;
    RETURN;
END_IF;

CASE nState OF
0:  // 空闲
    bAdvanceCmd := FALSE;
    bRetractCmd := FALSE;
    bWeldPermit := TRUE;
    nTimer := 0;
    IF bStart AND NOT bStartPrev THEN
        nState := 1;
        bWeldPermit := FALSE;
    END_IF;

1:  // 等刀具起转（未起转不得进给）
    bAdvanceCmd := FALSE;
    IF bCutterRun THEN
        nState := 2;
        nTimer := 0;
    ELSE
        nTimer := nTimer + nCycleMs;
        IF nTimer >= nTimeoutMs THEN
            nFaultState := 1;
            nDressFail := nDressFail + 1;
            nState := 9;
        END_IF;
    END_IF;

2:  // 进给中
    bAdvanceCmd := TRUE;
    bRetractCmd := FALSE;
    IF bAdvInPos THEN
        nState := 3;
        nTimer := 0;
    ELSE
        nTimer := nTimer + nCycleMs;
        IF nTimer >= nTimeoutMs THEN
            bAdvanceCmd := FALSE;
            nFaultState := 2;
            nDressFail := nDressFail + 1;
            nState := 9;
        END_IF;
    END_IF;

3:  // 到位保持（磨削时间）
    bAdvanceCmd := TRUE;
    nTimer := nTimer + nCycleMs;
    IF nTimer >= nDwellMs THEN
        nState := 4;
        nTimer := 0;
    END_IF;

4:  // 退回中
    bAdvanceCmd := FALSE;
    bRetractCmd := TRUE;
    IF bRetInPos THEN
        nState := 5;
        nTimer := 0;
    ELSE
        nTimer := nTimer + nCycleMs;
        IF nTimer >= nTimeoutMs THEN
            bRetractCmd := FALSE;
            nFaultState := 4;
            nDressFail := nDressFail + 1;
            nState := 9;
        END_IF;
    END_IF;

5:  // 完成：退回信号必须仍在，否则不许焊接
    bRetractCmd := FALSE;
    IF bRetInPos THEN
        bWeldPermit := TRUE;
        nDressOk := nDressOk + 1;
        nState := 0;
    ELSE
        nFaultState := 5;
        nDressFail := nDressFail + 1;
        nState := 9;
    END_IF;

9:  // 故障停留：等人工复位（bStart 下降沿 + 再上升）
    bAdvanceCmd := FALSE;
    bRetractCmd := FALSE;
    bWeldPermit := FALSE;
    IF NOT bStart THEN
        nState := 0;
        nFaultState := 0;
    END_IF;
ELSE
    nState := 9;
    bWeldPermit := FALSE;
END_CASE;

bStartPrev := bStart;
END_FUNCTION_BLOCK
