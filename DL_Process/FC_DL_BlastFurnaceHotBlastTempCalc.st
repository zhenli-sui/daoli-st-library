(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BlastFurnaceHotBlastTempCalc
 * 类型 (Type)           : FUNCTION : REAL
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   热风炉出口热风温度核算。
 *   由冷风入口温度、热风炉蓄热升温量与管路散热损失，算出实际入炉热风温度，
 *   低于目标时提示换炉或提高煤气量。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据热风炉显热平衡：T_out = T_in + ΔT_蓄热 - ΔT_散热
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 冷风温度 0..300 ℃；蓄热升温 0..900 ℃；散热损失 0..150 ℃；目标温度 900..1350 ℃
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rColdTempC        : REAL ｜ 冷风入口温度 ℃
// [IN] rHeatRiseC        : REAL ｜ 蓄热升温量 ℃
// [IN] rLossC            : REAL ｜ 管路散热损失 ℃
// [IN] rTargetC          : REAL ｜ 目标热风温度 ℃
// [OUT] rHotTempC         : REAL ｜ 实际热风温度 ℃
// [OUT] rShortfallC       : REAL ｜ 距目标温差 ℃
// [OUT] bLow              : BOOL ｜ 低于目标
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: T_hot=Cold+Rise-Loss；Shortfall=Target-T_hot
// 调用示例 / usage:
//   rT := FC_DL_BlastFurnaceHotBlastTempCalc(120.0, 1080.0, 35.0, 1150.0, rHot, rShort, bLow, bOk);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BlastFurnaceHotBlastTempCalc : REAL
VAR_INPUT
    rColdTempC  : REAL   ; // 冷风入口温度 ℃
    rHeatRiseC  : REAL   ; // 蓄热升温量 ℃
    rLossC      : REAL   ; // 管路散热损失 ℃
    rTargetC    : REAL   ; // 目标热风温度 ℃

END_VAR
VAR_OUTPUT
    rHotTempC   : REAL   ; // 实际热风温度 ℃
    rShortfallC : REAL   ; // 距目标温差 ℃
    bLow        : BOOL   ; // 低于目标
    bOk         : BOOL   ; // 参数合法

END_VAR
VAR
        rHot : REAL ;  // 中间热风温度
END_VAR
        rHotTempC := 0.0;
        rShortfallC := 0.0;
        bLow := FALSE;
        bOk := FALSE;
        (* 蓄热升温为零说明热风炉未投用 *)
        IF rHeatRiseC <= 0.0 THEN
            RETURN;
        END_IF;
        IF (rColdTempC < 0.0) OR (rLossC < 0.0) THEN
            RETURN;
        END_IF;
        (* 显热叠加后减去管路散热 *)
        rHot := rColdTempC + rHeatRiseC - rLossC;
        rHotTempC := rHot;
        rShortfallC := rTargetC - rHot;
        bLow := rHot < rTargetC;
        bOk := TRUE;
        FC_DL_BlastFurnaceHotBlastTempCalc := rHot;
END_FUNCTION
