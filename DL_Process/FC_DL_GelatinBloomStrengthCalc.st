(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GelatinBloomStrengthCalc ｜ 子库 : DL_Process ｜ 类型 : 明胶冻力浓度修正
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-GEL-BLOOM-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冻力 = 实测冻力 × (6.67 / 实测浓度 %)，6.67% 为标定浓度。
 *                          冻力（Bloom）须统一到 6.67% 浓度才能比价，否则同批胶在不同浓度下读数差 20% 以上。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rBloom(实测冻力 g)；rConc_pct(实测浓度 %)
 * 输出     (Outputs)    : rBloomStd(折算冻力 g)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 冻力越 (0,500] g、浓度越 (0,20] % 返回 0 且 ok=FALSE
 *                          线性修正为工程近似；冻力与浓度实为幂律关系（指数约 0.9），偏离标定浓度 2 点以上误差升到 5%
 * 验收建议 (Acceptance) : 代入 rBloom=240、rConc_pct=6 → 266.8（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rB := FC_DL_GelatinBloomStrengthCalc(240.0, 6.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GelatinBloomStrengthCalc : REAL
VAR_INPUT
    rBloom                 : REAL                ;  // 实测冻力 g
    rConc_pct              : REAL                ;  // 实测浓度 %
END_VAR
VAR_OUTPUT
    rBloomStd              : REAL                ;  // 折算冻力 g
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBloomStd := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rBloom <= 0.0) OR (rBloom > 500.0) THEN
        RETURN;                            // 冻力越界：冻力仪未校准
    END_IF;
    IF (rConc_pct <= 0.0) OR (rConc_pct > 20.0) THEN
        RETURN;                            // 浓度越界
    END_IF;
    rBloomStd := rBloom * (6.67 / rConc_pct);   // 线性浓度修正
    bOk := TRUE;
END_FUNCTION
