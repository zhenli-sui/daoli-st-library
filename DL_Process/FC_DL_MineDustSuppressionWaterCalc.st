(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MineDustSuppressionWaterCalc
 * 类型 (Type)           : FC（矿山：降尘用水量与喷嘴数核算）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山防尘
 * 功能 (Function)       : 综掘/综采面的喷雾降尘水量按产尘强度确定，水量不足降尘率
 *                         直线下降，过量则恶化作业环境并浪费水仓容量。本函数按
 *                         单喷嘴流量与覆盖宽度算所需喷嘴数与总耗水量，并核对与
 *                         供水管路能力的匹配。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据喷雾降尘水量与喷嘴布置
 *                         经验关系独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 喷嘴流量为 0 返回 -1。
 * 轮次 (Round)          : AUTHOR-R158 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rFaceWidthM   : REAL ｜ 工作面宽度（m）
// [IN ] rCoverPerNozM : REAL ｜ 单喷嘴有效覆盖宽度（m，默认 1.5）
// [IN ] rNozLpm       : REAL ｜ 单喷嘴流量（L/min，默认 4.0）
// [IN ] rSupplyLpm    : REAL ｜ 供水能力（L/min）
// [OUT] nNozzles      : INT  ｜ 所需喷嘴数
// [OUT] rTotalLpm     : REAL ｜ 总耗水量（L/min）
// [OUT] bSupplyShort  : BOOL ｜ 供水不足
// 调用示例 / usage: rT := FC_DL_MineDustSuppressionWaterCalc(4.2, 1.5, 4.0, 30.0, nNoz, bShort);
// 扫描周期 / scan:   变更工作面参数时调用
// 运行环境 / env:   IEC 61131-3 标准 ST；跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_MineDustSuppressionWaterCalc : REAL
VAR_INPUT
    rFaceWidthM   : REAL;
    rCoverPerNozM : REAL := 1.5;
    rNozLpm       : REAL := 4.0;
    rSupplyLpm    : REAL;
END_VAR
VAR_OUTPUT
    nNozzles     : INT;
    bSupplyShort : BOOL;
END_VAR
VAR
    rN : REAL;
END_VAR

nNozzles := 0;
bSupplyShort := FALSE;

IF (rCoverPerNozM <= 0.0) OR (rNozLpm <= 0.0) OR (rFaceWidthM <= 0.0) THEN
    FC_DL_MineDustSuppressionWaterCalc := -1.0;
    RETURN;
END_IF

rN := rFaceWidthM / rCoverPerNozM;
nNozzles := REAL_TO_INT(rN);
IF rN - INT_TO_REAL(nNozzles) > 0.001 THEN
    nNozzles := nNozzles + 1;                    // 不足一个覆盖宽度也要布一只
END_IF

FC_DL_MineDustSuppressionWaterCalc := INT_TO_REAL(nNozzles) * rNozLpm;
bSupplyShort := FC_DL_MineDustSuppressionWaterCalc > rSupplyLpm;
END_FUNCTION
