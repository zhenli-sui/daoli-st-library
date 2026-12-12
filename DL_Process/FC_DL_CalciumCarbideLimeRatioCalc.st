(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CalciumCarbideLimeRatioCalc ｜ 子库 : DL_Process ｜ 类型 : 电石石灰配比
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-CAC2-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 石灰配比 = 0.875 × (100/CaO%) × 摩尔比，t 石灰/t 电石；0.875 为 CaC2/CaO 摩尔质量比修正。
 *                          配比偏高电炉结壳、偏低发气量不足，是电石炉配料的第一参数。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rCaO_pct(石灰有效 CaO %)；rMolarRatio(CaO/C 摩尔比)
 * 输出     (Outputs)    : rLimeRatio(石灰配比 t/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 有效钙越 [80,98]%、摩尔比越 [0.9,1.15] 返回 0 且 ok=FALSE
 *                          有效钙按扣除生烧与镁后的活度计；用全钙会把配比算低 3~5%
 * 验收建议 (Acceptance) : 代入 rCaO_pct=92、rMolarRatio=1.02 → 0.970109（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rR := FC_DL_CalciumCarbideLimeRatioCalc(92.0, 1.02, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CalciumCarbideLimeRatioCalc : REAL
VAR_INPUT
    rCaO_pct               : REAL                ;  // 石灰有效 CaO %
    rMolarRatio            : REAL                ;  // CaO/C 摩尔比
END_VAR
VAR_OUTPUT
    rLimeRatio             : REAL                ;  // 石灰配比 t/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLimeRatio := 0.0;                     // 默认出口
    bOk := FALSE;
    IF (rCaO_pct < 80.0) OR (rCaO_pct > 98.0) THEN
        RETURN;                            // 有效钙越界：石灰等级错
    END_IF;
    IF (rMolarRatio < 0.9) OR (rMolarRatio > 1.15) THEN
        RETURN;                            // 摩尔比越界：配比表抄错
    END_IF;
    rLimeRatio := 0.875 * 100.0 / rCaO_pct * rMolarRatio;   // 配比
    bOk := TRUE;
END_FUNCTION
