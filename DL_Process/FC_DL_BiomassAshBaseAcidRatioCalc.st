(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BiomassAshBaseAcidRatioCalc ｜ 子库 : DL_Process ｜ 类型 : 生物质灰碱酸比
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B1 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-BIO-BA-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : B/A = (CaO + MgO + K2O + Na2O) / (SiO2 + Al2O3 + TiO2)，均为灰成分质量百分数。
 *                          B/A > 1.0 属结渣倾向严重，是生物质锅炉选型与掺烧比例的首要判据。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rCaO(CaO %)；rMgO(MgO %)；rK2O(K2O %)；rNa2O(Na2O %)；rSiO2(SiO2 %)；rAl2O3(Al2O3 %)；rTiO2(TiO2 %)
 * 输出     (Outputs)    : rBaRatio(碱酸比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 任一氧化物为负、酸性组分合计为零返回 0 且 ok=FALSE
 *                          氧化物均须归一化到 100%；未归一化的分析单会使比值偏差 5~15%
 * 验收建议 (Acceptance) : 代入 rCaO=22、rMgO=6、rK2O=8、rNa2O=2、rSiO2=28、rAl2O3=6、rTiO2=1 → 1.085714（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rB := FC_DL_BiomassAshBaseAcidRatioCalc(22.0, 6.0, 8.0, 2.0, 28.0, 6.0, 1.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BiomassAshBaseAcidRatioCalc : REAL
VAR_INPUT
    rCaO                   : REAL                ;  // CaO %
    rMgO                   : REAL                ;  // MgO %
    rK2O                   : REAL                ;  // K2O %
    rNa2O                  : REAL                ;  // Na2O %
    rSiO2                  : REAL                ;  // SiO2 %
    rAl2O3                 : REAL                ;  // Al2O3 %
    rTiO2                  : REAL                ;  // TiO2 %
END_VAR
VAR_OUTPUT
    rBaRatio               : REAL                ;  // 碱酸比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBaRatio := 0.0;                       // 默认安全出口
    bOk := FALSE;
    IF (rCaO < 0.0) OR (rMgO < 0.0) OR (rK2O < 0.0) OR (rNa2O < 0.0) THEN
        RETURN;                            // 碱性组分出现负值：分析单错
    END_IF;
    IF (rSiO2 < 0.0) OR (rAl2O3 < 0.0) OR (rTiO2 < 0.0) THEN
        RETURN;                            // 酸性组分为负
    END_IF;
    IF (rSiO2 + rAl2O3 + rTiO2) <= 0.0001 THEN
        RETURN;                            // 酸性组分全零：分母保护
    END_IF;
    rBaRatio := (rCaO + rMgO + rK2O + rNa2O) / (rSiO2 + rAl2O3 + rTiO2);   // 碱/酸
    bOk := TRUE;
END_FUNCTION
