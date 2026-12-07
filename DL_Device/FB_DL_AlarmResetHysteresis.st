(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmResetHysteresis
 * 类型 (Type)           : FB（带回差 + 延时清除的模拟量报警）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 模拟量越限报警的迟滞与清除延时：值上穿设定点即报警，回落到
 *                         「设定点 - 回差」以下并持续设定时长才解除。消除实测值在设定点
 *                         附近抖动导致的报警闪烁（现场最典型的「报警灯抽筋」）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 62682 第 8 章「死区（deadband）
 *                         与延时」设计原则、ISA-18.2 关于报警抖动抑制的要求，以及
 *                         IEC 61131-3 第 3 版 TON 语义；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         全程 LREAL 比较与标准 TON，零厂商方言。
 * 接口约定 (Contract)   : 本块只处理「高限」方向；低限报警请取反后送入（bInvert 由上层做，
 *                         避免本块承担两种方向的隐含语义）。fHyst 取绝对值，负值不报错。
 *                         fHyst ≤ 0 时退化为无回差（仅靠延时去抖）。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn         : BOOL  ｜ 使能；FALSE 时清报警并联锁复位计时
// [IN   ] fValue      : LREAL ｜ 实测工程量（已换算，非原始寄存器值）
// [IN   ] fTrip       : LREAL ｜ 报警设定点（高限）
// [IN   ] fHyst       : LREAL ｜ 回差带宽，取绝对值；建议 ≥ 2 倍测量噪声幅值
// [IN   ] tClearDelay : TIME  ｜ 回落至释放带以下后仍需持续的时长，≤0 表示立即解除
// [IN   ] bForceClear : BOOL  ｜ 强制复位（检修/试车用），优先于一切判定
// [OUT  ] bAlarm      : BOOL  ｜ 报警位
// [OUT  ] bClearing   : BOOL  ｜ TRUE = 已进入释放带但清除延时未到（HMI 可显示「恢复中」）
// [OUT  ] fMargin     : LREAL ｜ 当前值与释放阈值的距离（正值=仍在释放带上方）
// 判定口径 / rule: 置位条件 fValue ≥ fTrip（瞬时，不延时，保证安全侧快速响应）；
//   复位条件 fValue ≤ fTrip - |fHyst| 且持续 tClearDelay（默认方向偏向「宁可多报」）
// 调用示例 / usage: fbHi(bEn := TRUE, fValue := fTank, fTrip := 8.5, fHyst := 0.2,
//   tClearDelay := T#5S, bForceClear := FALSE); bHiAlm := fbHi.bAlarm;
// 扫描周期 / scan:  每扫描调用一次；TON 需连续调用推进，勿置于条件分支内跳过
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmResetHysteresis
VAR_INPUT
    bEn         : BOOL;
    fValue      : LREAL;
    fTrip       : LREAL;
    fHyst       : LREAL;
    tClearDelay : TIME;
    bForceClear : BOOL;
END_VAR
VAR_OUTPUT
    bAlarm    : BOOL;
    bClearing : BOOL;
    fMargin   : LREAL;
END_VAR
VAR
    fH      : LREAL;
    fRel    : LREAL;
    tonC    : TON;
    bInBand : BOOL;
END_VAR

IF (NOT bEn) OR bForceClear THEN
    bAlarm := FALSE;
    bClearing := FALSE;
    fMargin := 0.0;
    tonC(IN := FALSE, PT := tClearDelay);
    RETURN;
END_IF;

IF fHyst < 0.0 THEN
    fH := -fHyst;
ELSE
    fH := fHyst;
END_IF;

fRel := fTrip - fH;
fMargin := fValue - fRel;
bInBand := (fValue <= fRel);

IF NOT bAlarm THEN
    bClearing := FALSE;
    tonC(IN := FALSE, PT := tClearDelay);
    IF fValue >= fTrip THEN
        bAlarm := TRUE;
    END_IF;
    RETURN;
END_IF;

(* 已报警：等待回落到释放带以下并满足清除延时 *)
IF bInBand THEN
    bClearing := TRUE;
    tonC(IN := TRUE, PT := tClearDelay);
    IF (tClearDelay <= T#0S) OR tonC.Q THEN
        bAlarm := FALSE;
        bClearing := FALSE;
        tonC(IN := FALSE, PT := tClearDelay);
    END_IF;
ELSE
    bClearing := FALSE;
    tonC(IN := FALSE, PT := tClearDelay);
END_IF;

END_FUNCTION_BLOCK
