(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TextileWinderYarnClearer
 * 类型 (Type)           : FB（含状态机与切除计数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·纺织（络筒清纱）
 * 功能 (Function)       : 络筒机电子清纱器的三级缺陷分级与切除。按直径偏差与缺陷长度两个维度
 *                         判粗节/细节/棉结：棉结是"短而粗"，粗节是"长而粗"，细节是"长而细"。
 *                         仅按直径判会把短棉结当粗节多切，按长度先分类才不会误切。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 USTER Classimat 缺陷分级（短粗/长粗/细节
 *                         按长度档位划分）与电子清纱器三级门限惯例；独立实现，未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；状态用 INT + CASE，无定时器依赖。
 * 接口约定 (Contract)   : 每扫描周期调用一次；切除保持时长由 nHoldCycles 按扫描周期折算。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable      : BOOL ｜ 清纱器投入
// [IN   ] rSpeedMpm    : REAL ｜ 纱线速度 m/min
// [IN   ] rDiaDevPct   : REAL ｜ 直径偏差 %（正=粗）
// [IN   ] rFaultLenMm  : REAL ｜ 缺陷长度 mm
// [IN   ] rThickPct    : REAL ｜ 粗节直径门限 %
// [IN   ] rThinPct     : REAL ｜ 细节直径门限 %（正数，内部取负向比较）
// [IN   ] rNepPct      : REAL ｜ 棉结直径门限 %
// [IN   ] rMinLenMm    : REAL ｜ 粗节/细节最短长度 mm
// [IN   ] rNepMaxLenMm : REAL ｜ 棉结最长长度 mm
// [OUT  ] bCut         : BOOL ｜ 切除动作输出
// [OUT  ] nClass       : INT  ｜ 0 无 1 粗节 2 细节 3 棉结
// [OUT  ] nCutCount    : DINT ｜ 累计切除次数
// [OUT  ] nState       : INT  ｜ 0 停用 10 监测 20 切除
// [OUT  ] bYarnBreak   : BOOL ｜ 速度丢失判断纱
// [RET  ] 无
// 计算口径 / formula: 先按长度分短/长，再按直径分级；切除保持 nHoldCycles 个扫描周期
// 调用示例 / usage:
//   fbClearer(bEnable := TRUE, rSpeedMpm := 1200.0, rDiaDevPct := 145.0,
//   rFaultLenMm := 2.0, rThickPct := 140.0, rThinPct := 30.0, rNepPct := 200.0,
//   rMinLenMm := 8.0, rNepMaxLenMm := 4.0);
// 扫描周期 / scan:  10 ms 周期；切除保持 20 周期（200 ms），断纱确认 300 周期（3 s）
// 运行环境 / env:   IEC 61131-3 标准 ST；CASE 带 ELSE 兜底，状态不会卡死
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_TextileWinderYarnClearer
VAR_INPUT
    bEnable      : BOOL;   // 投入 / Enable
    rSpeedMpm    : REAL;   // 纱速 [m/min] / Yarn speed [m/min]
    rDiaDevPct   : REAL;   // 直径偏差 [%] / Diameter deviation [%]
    rFaultLenMm  : REAL;   // 缺陷长度 [mm] / Defect length [mm]
    rThickPct    : REAL;   // 粗节门限 [%] / Thick threshold [%]
    rThinPct     : REAL;   // 细节门限 [%] / Thin threshold [%]
    rNepPct      : REAL;   // 棉结门限 [%] / Nep threshold [%]
    rMinLenMm    : REAL;   // 最短长度 [mm] / Minimum length [mm]
    rNepMaxLenMm : REAL;   // 棉结最长 [mm] / Nep max length [mm]
END_VAR
VAR_OUTPUT
    bCut         : BOOL;   // 切除 / Cut
    nClass       : INT;    // 缺陷类别 / Defect class
    nCutCount    : DINT;   // 累计切除 / Cut counter
    nState       : INT;    // 状态 / State
    bYarnBreak   : BOOL;   // 断纱 / Yarn break
END_VAR
VAR
    nHoldLeft    : INT;    // 切除剩余保持周期 / Remaining hold cycles
    nSlowCnt     : INT;    // 低速累计周期 / Low speed cycles
    nCls         : INT;    // 本周期判定类别 / Classified this cycle
END_VAR
VAR CONSTANT
    ST_IDLE      : INT := 0;    // 停用 / Idle
    ST_MON       : INT := 10;   // 监测 / Monitoring
    ST_CUT       : INT := 20;   // 切除 / Cutting
    HOLD_CYCLES  : INT := 20;   // 切除保持 20 周期 @10 ms = 200 ms
    SLOW_LIMIT   : INT := 300;  // 低速确认 300 周期 @10 ms = 3 s
    SPEED_MIN    : REAL := 30.0;   // 最低运行速度 [m/min]
END_VAR

// 每周期先复位瞬时输出，避免上周期值被当成本周期结论
bCut := FALSE;
nClass := 0;
bYarnBreak := FALSE;

IF NOT bEnable THEN
    nState := ST_IDLE;
    nHoldLeft := 0;
    nSlowCnt := 0;
    RETURN;
END_IF;

// 断纱确认：速度低于最低运行速度且持续 SLOW_LIMIT 个周期
IF rSpeedMpm < SPEED_MIN THEN
    IF nSlowCnt < SLOW_LIMIT THEN
        nSlowCnt := nSlowCnt + 1;
    END_IF;
    IF nSlowCnt >= SLOW_LIMIT THEN
        bYarnBreak := TRUE;
    END_IF;
ELSE
    nSlowCnt := 0;
END_IF;

CASE nState OF
ST_IDLE:
    // 从停用恢复，直接进监测
    nState := ST_MON;

ST_MON:
    IF bYarnBreak THEN
        // 断纱时不判缺陷，避免把断头当粗节切除
        nCls := 0;
    ELSE
        nCls := 0;
        // 先按长度分档：短缺陷只可能是棉结，长缺陷才可能是粗节/细节
        IF rFaultLenMm <= rNepMaxLenMm THEN
            IF rDiaDevPct >= rNepPct THEN
                nCls := 3;
            END_IF;
        ELSIF rFaultLenMm >= rMinLenMm THEN
            IF rDiaDevPct >= rThickPct THEN
                nCls := 1;
            ELSIF rDiaDevPct <= (0.0 - rThinPct) THEN
                nCls := 2;
            END_IF;
        ELSE
            // 长度落在棉结上限与粗节下限之间：既不判棉结也不判粗节，留待下一段累积
            nCls := 0;
        END_IF;
    END_IF;

    IF nCls > 0 THEN
        nClass := nCls;
        bCut := TRUE;
        nCutCount := nCutCount + 1;
        nHoldLeft := HOLD_CYCLES;
        nState := ST_CUT;
    END_IF;

ST_CUT:
    // 切除保持期内持续输出，保证切刀电磁铁动作到位
    bCut := TRUE;
    nClass := 0;
    IF nHoldLeft > 0 THEN
        nHoldLeft := nHoldLeft - 1;
    END_IF;
    IF nHoldLeft <= 0 THEN
        bCut := FALSE;
        nState := ST_MON;
    END_IF;

ELSE
    // 未知状态一律回到监测，绝不停在未知态
    nState := ST_MON;
    nHoldLeft := 0;
END_CASE;
END_FUNCTION_BLOCK
