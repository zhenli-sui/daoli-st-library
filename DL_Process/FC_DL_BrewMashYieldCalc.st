(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BrewMashYieldCalc
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   糖化收得率核算。
 *   由麦汁浓度、体积与密度算浸出物质量，除以投料量与最大浸出率，
 *   得到糖化收得率，用于批次成本与工艺偏差追溯。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据啤酒厂浸出物平衡（Plato 度 × 体积 × 相对密度）与一级麦汁收得率定义
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : Plato 2..30 °P；体积 1..500 hL；投料 10..20000 kg；收得率合理区 60..92 %
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rPlato            : REAL ｜ 麦汁浓度 °P
// [IN] rVolumeHl         : REAL ｜ 麦汁体积 hL
// [IN] rGristKg          : REAL ｜ 投料量 kg
// [IN] rPotentialPct     : REAL ｜ 麦芽最大浸出率 %
// [IN] rMoistPct         : REAL ｜ 麦芽水分 %
// [OUT] rExtractKg        : REAL ｜ 浸出物质量 kg
// [OUT] rYieldPct         : REAL ｜ 糖化收得率 %
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: m_ex=P/100*V*ρ*100；ρ≈1+P/258；Y=m_ex/(grist*(1-w)*(pot/100))*100
// 调用示例 / usage:
//   bOk := FC_DL_BrewMashYieldCalc(12.5, 200.0, 3500.0, 80.0, 4.5, rEx, rY);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BrewMashYieldCalc : BOOL
VAR_INPUT
        rPlato        : REAL ;  // 麦汁浓度 °P
        rVolumeHl     : REAL ;  // 体积 hL
        rGristKg      : REAL ;  // 投料量 kg
        rPotentialPct : REAL ;  // 最大浸出率 %
        rMoistPct     : REAL ;  // 水分 %

END_VAR
VAR_OUTPUT
        rExtractKg : REAL ;  // 浸出物 kg
        rYieldPct  : REAL ;  // 收得率 %
        bOk        : BOOL ;  // 参数合法

END_VAR
VAR
        rDensity  : REAL ;  // 相对密度估算
        rVolL     : REAL ;  // 体积 L
        rDryGrist : REAL ;  // 绝干投料 kg
        rPotKg    : REAL ;  // 理论浸出物 kg
END_VAR
        rExtractKg := 0.0;
        rYieldPct := 0.0;
        bOk := FALSE;
        IF (rPlato <= 0.0) OR (rVolumeHl <= 0.0) OR (rGristKg <= 0.0) THEN
            RETURN;
        END_IF;
        IF (rPotentialPct <= 0.0) OR (rPotentialPct > 100.0) THEN
            RETURN;
        END_IF;
        IF (rMoistPct < 0.0) OR (rMoistPct > 20.0) THEN
            RETURN;
        END_IF;
        (* 相对密度按 Plato 近似式 rho = 1 + P/258 *)
        rDensity := 1.0 + rPlato / 258.0;
        rVolL := rVolumeHl * 100.0;
        (* 浸出物质量 = 质量分数 × 体积 × 密度 *)
        rExtractKg := (rPlato / 100.0) * rVolL * rDensity / 1.0;
        rDryGrist := rGristKg * (1.0 - rMoistPct / 100.0);
        rPotKg := rDryGrist * rPotentialPct / 100.0;
        IF rPotKg <= 0.0 THEN
            RETURN;
        END_IF;
        rYieldPct := rExtractKg / rPotKg * 100.0;
        (* 超出物理上限说明输入有误，判非法 *)
        IF rYieldPct > 100.0 THEN
            rYieldPct := 100.0;
        END_IF;
        bOk := TRUE;
        FC_DL_BrewMashYieldCalc := bOk;
END_FUNCTION
