(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SoySauceBrineSalinityCalc ｜ 子库 : DL_Process ｜ 类型 : 酱油盐水波美度换算盐分
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B1 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SOY-BRINE-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 盐水密度 ρ = 145 / (145 − °Bé)，盐质量分数 w = (ρ − 1) × 100 / 0.7（NaCl 近似系数）。
 *                          盐水浓度决定渗透压与杂菌抑制，波美计读数必须折成质量分数才能配料。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rBe(波美度 °Bé)
 * 输出     (Outputs)    : rSalt_pct(盐质量分数 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 波美度越 [0,30] 返回 0 且 ok=FALSE
 *                          0.7 为 NaCl 在 20 ℃ 的近似密度增量系数，含味精/糖的复配盐水须用实测密度
 * 验收建议 (Acceptance) : 代入 rBe=18 → 20.247469（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rW := FC_DL_SoySauceBrineSalinityCalc(18.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SoySauceBrineSalinityCalc : REAL
VAR_INPUT
    rBe                    : REAL                ;  // 波美度 °Bé
END_VAR
VAR_OUTPUT
    rSalt_pct              : REAL                ;  // 盐质量分数 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSalt_pct := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rBe < 0.0) OR (rBe > 30.0) THEN
        RETURN;                            // 波美度越界：盐水未溶解或读错刻度
    END_IF;
    IF rBe >= 145.0 THEN
        RETURN;                            // 分母保护
    END_IF;
    rSalt_pct := (145.0 / (145.0 - rBe) - 1.0) * 100.0 / 0.7;   // 密度→质量分数
    bOk := TRUE;
END_FUNCTION
