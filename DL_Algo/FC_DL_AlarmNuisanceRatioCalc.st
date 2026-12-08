(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmNuisanceRatioCalc
 * 类型 (Type)           : FUNCTION : REAL
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   无效（骚扰）报警占比核算。
 *   以短时自恢复报警数占总报警数比例衡量报警质量，
 *   超限提示按报警合理化流程清理，避免淹没真实报警。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA 18.2 骚扰报警（nuisance alarm）治理指标与常见 5 % 控制目标
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 短时报警数 0..100000；总数 1..100000；限值 1..50 %
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] nShortCount       : INT ｜ 短时自恢复报警数
// [IN] nTotalCount       : INT ｜ 总报警数
// [IN] rLimitPct         : REAL ｜ 限值 %
// [OUT] bOverLimit        : BOOL ｜ 超限
// 计算口径 / formula: ratio=short/total*100；ratio>limit 超限
// 调用示例 / usage:
//   rR := FC_DL_AlarmNuisanceRatioCalc(18, 200, 5.0, bOver);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmNuisanceRatioCalc : REAL
VAR_INPUT
        nShortCount : INT  ;  // 短时报警数
        nTotalCount : INT  ;  // 总报警数
        rLimitPct   : REAL ;  // 限值 %

END_VAR
VAR_OUTPUT
        bOverLimit : BOOL ;  // 超限

END_VAR
VAR
        rRatio : REAL ;  // 占比
END_VAR
        bOverLimit := FALSE;
        IF (nShortCount < 0) OR (nTotalCount <= 0) THEN
            FC_DL_AlarmNuisanceRatioCalc := 0.0;
            RETURN;
        END_IF;
        IF (rLimitPct <= 0.0) OR (rLimitPct > 100.0) THEN
            FC_DL_AlarmNuisanceRatioCalc := 0.0;
            RETURN;
        END_IF;
        (* 短时报警数不可能超过总数，超出按满值处理并仍报超限 *)
        IF nShortCount > nTotalCount THEN
            rRatio := 100.0;
        ELSE
            rRatio := INT_TO_REAL(nShortCount) / INT_TO_REAL(nTotalCount) * 100.0;
        END_IF;
        bOverLimit := rRatio > rLimitPct;
        FC_DL_AlarmNuisanceRatioCalc := rRatio;
END_FUNCTION
