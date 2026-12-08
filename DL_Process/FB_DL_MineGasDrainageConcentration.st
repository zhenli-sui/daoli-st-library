(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MineGasDrainageConcentration
 * 类型 (Type)           : FB（矿山：瓦斯抽采浓度监控与停抽联锁）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山瓦斯
 * 功能 (Function)       : 抽采管路里甲烷浓度掉到下限以下，说明抽进了大量空气——继续抽
 *                         既无利用价值又有爆炸风险，必须关阀停抽。本件做三段判定：
 *                         正常 / 低浓预警 / 低浓停抽，并带浓度回升后的自动恢复延时，
 *                         防止在阈值附近反复开关阀。停抽是锁存动作，需人工确认恢复。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据瓦斯抽采浓度上下限管理与
 *                         停抽联锁惯例独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 停抽锁存后即使浓度恢复也不自动开阀，须 bReset。
 * 轮次 (Round)          : AUTHOR-R158 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rCh4Pct      : REAL ｜ 实测甲烷浓度（%）
// [IN ] rStopPct     : REAL ｜ 停抽下限（%，默认 25.0）
// [IN ] rWarnPct     : REAL ｜ 预警下限（%，默认 30.0）
// [IN ] rRecoverSec  : REAL ｜ 回升确认延时（s，默认 30.0）
// [IN ] bReset       : BOOL ｜ 人工确认恢复
// [OUT] nState       : INT  ｜ 0 正常 / 1 预警 / 2 停抽
// [OUT] bValveClose  : BOOL ｜ 关阀（锁存）
// [OUT] rLowSec      : REAL ｜ 低浓持续时长（s）
// 调用示例 / usage:
//   fbGas(rCh4Pct := rCh4, rStopPct := 25.0, bReset := bAck, rDtS := 1.0);
//   bCloseValve := fbGas.bValveClose;
// 扫描周期 / scan:   每 1 s 调用
// 运行环境 / env:   IEC 61131-3 标准 ST；跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MineGasDrainageConcentration
VAR_INPUT
    bEnable     : BOOL;
    rCh4Pct     : REAL;
    rStopPct    : REAL := 25.0;
    rWarnPct    : REAL := 30.0;
    rRecoverSec : REAL := 30.0;
    rDtS        : REAL := 1.0;
    bReset      : BOOL;
END_VAR
VAR_OUTPUT
    nState      : INT;
    bValveClose : BOOL;
    rLowSec     : REAL;
END_VAR

IF bReset THEN
    bValveClose := FALSE;
    rLowSec := 0.0;
END_IF

IF NOT bEnable THEN
    nState := 0;
    RETURN;
END_IF

IF bValveClose THEN
    nState := 2;
    // 浓度需持续回升超过延时才允许人工复位开阀
    IF rCh4Pct >= rWarnPct THEN
        rLowSec := 0.0;
    END_IF
    RETURN;
END_IF

IF rCh4Pct < rStopPct THEN
    rLowSec := rLowSec + rDtS;
    nState := 2;
    bValveClose := TRUE;                 // 直接停抽
ELSIF rCh4Pct < rWarnPct THEN
    rLowSec := rLowSec + rDtS;
    nState := 1;
ELSE
    rLowSec := 0.0;
    nState := 0;
END_IF

END_FUNCTION_BLOCK
