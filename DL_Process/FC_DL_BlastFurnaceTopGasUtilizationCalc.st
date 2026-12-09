(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BlastFurnaceTopGasUtilizationCalc
 * 类型 (Type)           : FUNCTION : REAL
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   高炉炉顶煤气利用率核算。
 *   由炉顶煤气 CO 与 CO2 体积分数算出 ηCO = CO2/(CO+CO2)，
 *   用于判断炉况顺行程度与间接还原比例。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据高炉煤气利用率 ηCO = CO2/(CO+CO2)（正常 45~55 %）的炉况判据
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : CO 体积分数 0..100 %；CO2 体积分数 0..100 %；两者之和 >0
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rCoPct            : REAL ｜ CO 体积分数 %
// [IN] rCo2Pct           : REAL ｜ CO2 体积分数 %
// [OUT] rEtaPct           : REAL ｜ 煤气利用率 %
// [OUT] bPoor             : BOOL ｜ 炉况不顺
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: Eta=CO2/(CO+CO2)*100
// 调用示例 / usage:
//   rEta := FC_DL_BlastFurnaceTopGasUtilizationCalc(24.0, 22.0, rEta2, bPoor, bOk);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BlastFurnaceTopGasUtilizationCalc : REAL
VAR_INPUT
    rCoPct  : REAL   ; // CO 体积分数 %
    rCo2Pct : REAL   ; // CO2 体积分数 %

END_VAR
VAR_OUTPUT
    rEtaPct : REAL   ; // 煤气利用率 %
    bPoor   : BOOL   ; // 炉况不顺
    bOk     : BOOL   ; // 参数合法

END_VAR
VAR
        rSum : REAL ;  // CO+CO2 合计 %
END_VAR
        rEtaPct := 0.0;
        bPoor := FALSE;
        bOk := FALSE;
        (* 分母为零说明取样无效或煤气分析仪故障 *)
        rSum := rCoPct + rCo2Pct;
        IF rSum <= 0.0 THEN
            RETURN;
        END_IF;
        IF (rCoPct < 0.0) OR (rCo2Pct < 0.0) THEN
            RETURN;
        END_IF;
        rEtaPct := rCo2Pct / rSum * 100.0;
        (* 低于 40 % 说明间接还原不足、炉况偏冷 *)
        bPoor := rEtaPct < 40.0;
        bOk := TRUE;
        FC_DL_BlastFurnaceTopGasUtilizationCalc := rEtaPct;
END_FUNCTION
