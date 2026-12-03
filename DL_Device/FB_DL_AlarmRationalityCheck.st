(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmRationalityCheck
 * 类型 (Type)           : FB（跨周期趋势判定）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 模拟量「合理性校验」：不判断值本身对不对，而判断这个值**是否
 *                         还像在测真实过程**。四类退化各有独立标志——长期不动（冻结）、
 *                         单周期跳变过大（噪声/接触不良）、超量程（接线/量程配错）、
 *                         双通道偏差过大（其中一个坏）。这类判定必须由数据自己说话，
 *                         否则仪表坏了系统照样「稳定运行」，直到产品批量报废。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60770 变送器性能表述、NAMUR
 *                         NE 43 故障信息分级思路，以及 IEC 61508-6 诊断覆盖率对「信号
 *                         合理性检查」的要求；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         实数比较带除零保护，无 EXPT/开方等方言差异算子。
 * 接口约定 (Contract)   : 冻结判定要求「变化量 < rStillBand 持续 nStillScans 个周期」，
 *                         且 bProcessRunning=TRUE 才计（停机时值本来就不动）；
 *                         跳变判定按单周期差值绝对值，与量程无关，单位同 rValue；
 *                         双通道只在 bDualUsed=TRUE 时判，rLimitBand 为过程噪声带宽。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn            : BOOL ｜ 使能
// [IN   ] bProcessRunning: BOOL ｜ 工艺运行中（冻结判定前提）
// [IN   ] rValue         : REAL ｜ 主通道测量值
// [IN   ] rValueB        : REAL ｜ 冗余通道值（bDualUsed=FALSE 时忽略）
// [IN   ] bDualUsed      : BOOL ｜ 是否启用双通道比对
// [IN   ] rLo            : REAL ｜ 量程下限
// [IN   ] rHi            : REAL ｜ 量程上限（须 > rLo，否则置 bConfigErr）
// [IN   ] rStillBand     : REAL ｜ 冻结判定死区（如 0.1）
// [IN   ] nStillScans    : INT ｜ 冻结判定所需连续周期数（如 300 次 = 30 s@100 ms）
// [IN   ] rJumpMax       : REAL ｜ 单周期允许最大跳变（如量程的 20%）
// [IN   ] rDualDevMax    : REAL ｜ 双通道允许偏差
// [OUT  ] wFlags         : WORD ｜ bit0 超量程 bit1 冻结 bit2 跳变 bit3 双通道偏差
// [OUT  ] nReason        : INT ｜ 首个命中原因编号（0 正常 / 1 / 2 / 3 / 4）
// [OUT  ] bValid         : BOOL ｜ 无任何标志（数据可用于控制）
// [OUT  ] rRatePerScan   : REAL ｜ 本周期变化量（带符号，诊断用）
// [OUT  ] bConfigErr     : BOOL ｜ 量程配置非法
// 调用示例 / usage: fbRat(bEn := TRUE, bProcessRunning := bRun, rValue := rPT1,
//   rValueB := rPT1R, bDualUsed := TRUE, rLo := 0.0, rHi := 1.6,
//   rStillBand := 0.05, nStillScans := 300, rJumpMax := 0.32, rDualDevMax := 0.05);
//   IF NOT fbRat.bValid THEN bUseValue := FALSE; END_IF
// 扫描周期 / scan:  必须定周期调用（nStillScans 以调用次数计），扫描周期变更后需重新整定
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmRationalityCheck
VAR_INPUT
    bEn             : BOOL;
    bProcessRunning : BOOL;
    rValue          : REAL;
    rValueB         : REAL;
    bDualUsed       : BOOL;
    rLo             : REAL;
    rHi             : REAL;
    rStillBand      : REAL;
    nStillScans     : INT;
    rJumpMax        : REAL;
    rDualDevMax     : REAL;
END_VAR
VAR_OUTPUT
    wFlags       : WORD;
    nReason      : INT;
    bValid       : BOOL;
    rRatePerScan : REAL;
    bConfigErr   : BOOL;
END_VAR
VAR
    rPrev    : REAL;
    nStill   : INT;
    bFirst   : BOOL;
    rDev     : REAL;
    bOR      : BOOL;
    bFrz     : BOOL;
    bJmp     : BOOL;
    bDual    : BOOL;
    wAcc     : WORD;
END_VAR

wFlags := 16#0000;
nReason := 0;
bValid := FALSE;
rRatePerScan := 0.0;
bConfigErr := FALSE;

IF NOT bEn THEN
    RETURN;
END_IF;

IF rHi <= rLo THEN
    bConfigErr := TRUE;
    RETURN;
END_IF;

(* 首次调用只建立基线，不做判定，避免上电瞬间误报 *)
IF NOT bFirst THEN
    bFirst := TRUE;
    rPrev := rValue;
    nStill := 0;
END_IF;

bOR := (rValue < rLo) OR (rValue > rHi);
rRatePerScan := rValue - rPrev;
bJmp := ABS(rRatePerScan) > rJumpMax;

(* 冻结：变化量在死区内且工艺在运行 *)
IF bProcessRunning AND (ABS(rRatePerScan) <= rStillBand) THEN
    nStill := nStill + 1;
ELSE
    nStill := 0;
END_IF;
bFrz := (nStillScans > 0) AND (nStill >= nStillScans);

bDual := FALSE;
IF bDualUsed THEN
    rDev := ABS(rValue - rValueB);
    bDual := rDev > rDualDevMax;
END_IF;

wAcc := 16#0000;
IF bOR THEN
    wAcc := wAcc OR 16#0001;
END_IF;
IF bFrz THEN
    wAcc := wAcc OR 16#0002;
END_IF;
IF bJmp THEN
    wAcc := wAcc OR 16#0004;
END_IF;
IF bDual THEN
    wAcc := wAcc OR 16#0008;
END_IF;
wFlags := wAcc;

IF bOR THEN
    nReason := 1;
ELSIF bFrz THEN
    nReason := 2;
ELSIF bJmp THEN
    nReason := 3;
ELSIF bDual THEN
    nReason := 4;
ELSE
    nReason := 0;
END_IF;

bValid := (wAcc = 16#0000);
rPrev := rValue;

END_FUNCTION_BLOCK
