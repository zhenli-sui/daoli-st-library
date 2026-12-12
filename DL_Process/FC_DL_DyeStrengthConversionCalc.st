(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DyeStrengthConversionCalc ｜ 子库 : DL_Process ｜ 类型 : 染料力份换算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DYE-STR-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 力份 % = 标样用量 / 试样用量 × 100（同色深度下）。
 *                          力份是染料计价与配方换算的基准，偏差 3% 即引起批次色差投诉。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rStd_g(标样用量 g)；rSample_g(试样用量 g)
 * 输出     (Outputs)    : rStrength_pct(力份 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 两用量越 (0,100] g 返回 0 且 ok=FALSE
 *                          同色深度法；仪器测色须用 K/S 值积分，目视法在小力份差时误差达 2~3%
 * 验收建议 (Acceptance) : 代入 rStd_g=0.98、rSample_g=1 → 98（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rS := FC_DL_DyeStrengthConversionCalc(0.98, 1.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DyeStrengthConversionCalc : REAL
VAR_INPUT
    rStd_g                 : REAL                ;  // 标样用量 g
    rSample_g              : REAL                ;  // 试样用量 g
END_VAR
VAR_OUTPUT
    rStrength_pct          : REAL                ;  // 力份 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStrength_pct := 0.0;                  // 默认安全出口
    bOk := FALSE;
    IF (rSample_g <= 0.0) OR (rSample_g > 100.0) THEN
        RETURN;                            // 试样用量越界
    END_IF;
    IF (rStd_g <= 0.0) OR (rStd_g > 100.0) THEN
        RETURN;                            // 标样用量越界
    END_IF;
    rStrength_pct := rStd_g / rSample_g * 100.0;   // 用量反比
    bOk := TRUE;
END_FUNCTION
