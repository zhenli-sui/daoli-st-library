(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimRangeBandJudge
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真·判定与激励
 * 功能 (Function)       :
 *   带死区的区间判定：判断测量值是否落在 [下限, 上限] 内，并给出超上/超下方向。
 *   死区（回差）用于抑制边界上的抖动翻转：
 *   ① 已在带内时，要跌出 **下限−死区 / 上限+死区** 才算超限；在带外时，要回到
 *      **下限+死区 / 上限−死区** 才算恢复——两个方向的门限不同，这是回差的本质，
 *      只做单向门限等于没做回差；
 *   ② 死区必须小于带宽的一半：死区 ≥ 半宽时带内带外区间互不重叠，状态会永久
 *      锁在初始态（表现为"一直是超限"，且怎么调都调不回来）；
 *   ③ 上下限相等合法（退化为设定点判定），此时死区须为 0，否则同样锁死。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60770（工业过程变送器
 *                         性能评定）中死区/回差定义，与 ISA-5.1 仪表回路图例的
 *                         开关量输出迟滞约定
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL
 * 接口约定 (Contract)   : 需调用方把上一周期的 bInPrev 回送（纯函数不做记忆）
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rVal    : REAL ｜ 本次测量值
// [IN ] rLo     : REAL ｜ 下限
// [IN ] rHi     : REAL ｜ 上限（≥ rLo）
// [IN ] rDead   : REAL ｜ 死区（≥0，且 < (rHi-rLo)/2；rHi=rLo 时必须为 0）
// [IN ] bInPrev : BOOL ｜ 上一周期判定结果（首周期给 FALSE）
// [OUT] bIn     : BOOL ｜ 本周期判定：TRUE=在带内
// [OUT] bOverHi : BOOL ｜ 超上限
// [OUT] bUnderLo: BOOL ｜ 低于下限
// [OUT] bBad    : BOOL ｜ 区间/死区非法
// [RET] 可判定    : BOOL（= NOT bBad）
// 计算口径 / formula: 带内→超限门限 = rLo-rDead / rHi+rDead；带外→恢复门限 = rLo+rDead / rHi-rDead
// 调用示例 / usage:
//   // 压力带 4.0~6.0 bar、死区 0.05：5.98 仍在带内，6.06 才判超上限
//   bOk := FC_DL_SimRangeBandJudge(rVal := 5.98, rLo := 4.0, rHi := 6.0, rDead := 0.05,
//            bInPrev := TRUE, bIn => bI, bOverHi => bH, bUnderLo => bL, bBad => bB);
//   // → bI=TRUE、bH=FALSE
// 扫描周期 / scan:  每周期调用一次，需回送 bInPrev；判定含状态记忆，属有意设计
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SimRangeBandJudge : BOOL
VAR_INPUT
    rVal    : REAL;
    rLo     : REAL;
    rHi     : REAL;
    rDead   : REAL;
    bInPrev : BOOL;
END_VAR
VAR_OUTPUT
    bIn      : BOOL;
    bOverHi  : BOOL;
    bUnderLo : BOOL;
    bBad     : BOOL;
END_VAR
VAR
    rSpan   : REAL;
    rHalf   : REAL;
END_VAR

FC_DL_SimRangeBandJudge := FALSE;
bIn := FALSE; bOverHi := FALSE; bUnderLo := FALSE; bBad := FALSE;

// 段 1｜区间与死区合法性
IF rHi < rLo THEN
    bBad := TRUE; RETURN;
END_IF;
IF rDead < 0.0 THEN
    bBad := TRUE; RETURN;
END_IF;
rSpan := rHi - rLo;
rHalf := rSpan * 0.5;
IF rSpan <= 0.0 THEN
    // 设定点判定：死区必须为 0，否则带内外区间完全分离、状态锁死
    IF rDead <> 0.0 THEN
        bBad := TRUE; RETURN;
    END_IF;
ELSIF rDead >= rHalf THEN
    bBad := TRUE; RETURN;
END_IF;

// 段 2｜按上一周期状态选门限（回差的核心：两个方向的门限不同）
IF bInPrev THEN
    // 在带内：跌出 LO-死区 或 涨破 HI+死区 才翻转
    IF rVal > (rHi + rDead) THEN
        bIn := FALSE; bOverHi := TRUE;
    ELSIF rVal < (rLo - rDead) THEN
        bIn := FALSE; bUnderLo := TRUE;
    ELSE
        bIn := TRUE;
    END_IF;
ELSE
    // 在带外：回到 LO+死区 与 HI-死区 之间才算恢复；
    // 介于 (HI-死区, HI] 与 [LO, LO+死区) 两段属"回差滞留区"，保持带外并沿用方向
    IF (rVal <= (rHi - rDead)) AND (rVal >= (rLo + rDead)) THEN
        bIn := TRUE;
    ELSIF rVal > (rHi - rDead) THEN
        bIn := FALSE; bOverHi := TRUE;
    ELSIF rVal < (rLo + rDead) THEN
        bIn := FALSE; bUnderLo := TRUE;
    ELSE
        bIn := FALSE;           // 理论上不可达（上下死区已覆盖全轴），保留收口
    END_IF;
END_IF;

FC_DL_SimRangeBandJudge := TRUE;
END_FUNCTION
