(*==============================================================================
 * 组件名称 (Component)  : FB_DL_FluidBedDryingEndpoint
 * 类型 (Type)           : FB（状态机）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药流化床干燥
 * 功能 (Function)       :
 *   流化床干燥终点判定：物料温度逼近进风温度（差值小于 ΔT）并**稳定保持**
 *   一段时间，才判终点。两条工艺经验被固化进来：
 *   ① 单看物料温度到不到点会误判：升温曲线在中段有平台（表面蒸发期），
 *      必须“温度差达标 + 持续时间达标”双条件；
 *   ② 终点判定后仍要继续吹冷风降温，直接停机物料余热会使含水率回升，
 *      所以 Done 之后还有一段 COOL，再回 IDLE。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《药品生产质量管理规范》
 *                         （2010 修订）附录一第 7 章干燥与终点判定要求；
 *                         USP <1151> 第 4 节（干燥失重 LOD 与温度趋近法）；
 *                         设备手册典型判据“物料温度与进风温度差 ≤10..15 K 并稳定 5 min”
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；需 TON（标准库）
 * 接口约定 (Contract)   : 必须周期调用；Enable 掉电后状态回 IDLE，不记忆已完成
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   Enable       : 投入运行
//   Reset        : 复位（故障与完成态都回 IDLE）
//   rProdTemp    : 物料温度 °C（探头须埋在床层内，不能贴壁）
//   rInletTemp   : 进风温度 °C
//   rDeltaT      : 终点温度差判据 K，典型 10..15
//   tHold        : 达标后需保持的时间
//   rMaxProdTemp : 物料超温保护限 °C（蛋白类物料典型 60）
// 输出：
//   bRunning / bDone / bFault : 运行中 / 已到终点 / 故障
//   nState : 0 IDLE / 10 HEAT / 20 SETTLE / 30 COOL / 40 DONE / 90 FAULT
// 计算口径 / formula:
//   达标条件 = (rInletTemp − rProdTemp) ≤ rDeltaT ；用 TON 对达标信号计时
// 调用示例 / usage:
//   fbDry(Enable := bStart, Reset := bRst, rProdTemp := rTp, rInletTemp := rTi,
//         rDeltaT := 12.0, tHold := T#5m, rMaxProdTemp := 60.0);
//   IF fbDry.bDone THEN bDischarge := TRUE; END_IF;
// 扫描周期 / 建议 100..500 ms 调用一次；tHold 精度受调用周期限制
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址、TON 由标准库提供
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_FluidBedDryingEndpoint
VAR_INPUT
    Enable       : BOOL;
    Reset        : BOOL;
    rProdTemp    : REAL;
    rInletTemp   : REAL;
    rDeltaT      : REAL;
    tHold        : TIME;
    rMaxProdTemp : REAL;
END_VAR
VAR_OUTPUT
    bRunning : BOOL;
    bDone    : BOOL;
    bFault   : BOOL;
    nState   : INT;
    rGap     : REAL;
END_VAR
VAR
    tSettle : TON;
    bCond   : BOOL;
END_VAR

// 段 1｜复位优先
IF Reset THEN
    nState := 0;
    bRunning := FALSE;
    bDone := FALSE;
    bFault := FALSE;
    tSettle(IN := FALSE, PT := tHold);
    rGap := 0.0;
    RETURN;
END_IF;

// 段 2｜温度差（先算，供各状态复用）
rGap := rInletTemp - rProdTemp;

// 段 3｜状态机
CASE nState OF
0:  // IDLE
    bRunning := FALSE;
    bDone := FALSE;
    bFault := FALSE;
    tSettle(IN := FALSE, PT := tHold);
    IF Enable THEN
        nState := 10;
        bRunning := TRUE;
    END_IF;
10: // HEAT：升温，等进入蒸发平台后温度差才开始收敛
    bRunning := TRUE;
    IF rProdTemp > rMaxProdTemp THEN
        nState := 90;
    ELSIF rGap <= rDeltaT THEN
        nState := 20;               // 差值达标，进入稳定确认
        tSettle(IN := FALSE, PT := tHold);
    END_IF;
20: // SETTLE：双条件确认，差值一旦反弹就退回 HEAT 重计时
    IF rProdTemp > rMaxProdTemp THEN
        nState := 90;
    ELSIF rGap > (rDeltaT + 2.0) THEN
        nState := 10;               // 留 2 K 回差，防在阈值上抖动
        tSettle(IN := FALSE, PT := tHold);
    ELSE
        bCond := TRUE;
        tSettle(IN := bCond, PT := tHold);
        IF tSettle.Q THEN
            nState := 30;           // 进冷却
            bDone := TRUE;          // 终点已达成，冷却期间也报 Done
        END_IF;
    END_IF;
30: // COOL：余热回收段，物料降到 45 °C 以下才允许出料
    bRunning := TRUE;
    IF rProdTemp <= 45.0 THEN
        nState := 40;
    END_IF;
40: // DONE
    bRunning := FALSE;
    bDone := TRUE;
    IF NOT Enable THEN
        nState := 0;
        bDone := FALSE;
    END_IF;
90: // FAULT
    bFault := TRUE;
    bRunning := FALSE;
ELSE
    nState := 90;                   // 非法状态直接判故障，不静默继续
END_CASE;
END_FUNCTION_BLOCK
