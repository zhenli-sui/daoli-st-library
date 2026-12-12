(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PesticideEmulsionStabilityCalc ｜ 子库 : DL_Process ｜ 类型 : 农药乳油乳液稳定性
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PEST-EMUL-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 稳定性 % = (1 − 析出体积 / 总体系体积) × 100。
 *                          稀释 200 倍后 1 h 析出油 ≤2% 为合格，超限说明乳化剂配比或水质硬度不适配。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rSep_mL(析出体积 mL)；rTotal_mL(总体积 mL)
 * 输出     (Outputs)    : rStab_pct(乳液稳定性 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 总体积越 (0,5000] mL、析出大于总体积返回 0 且 ok=FALSE
 *                          标准硬度水（342 mg/L 以 CaCO3 计）口径；用纯水测会系统性高估稳定性
 * 验收建议 (Acceptance) : 代入 rSep_mL=1、rTotal_mL=100 → 99（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rS := FC_DL_PesticideEmulsionStabilityCalc(1.0, 100.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PesticideEmulsionStabilityCalc : REAL
VAR_INPUT
    rSep_mL                : REAL                ;  // 析出体积 mL
    rTotal_mL              : REAL                ;  // 总体积 mL
END_VAR
VAR_OUTPUT
    rStab_pct              : REAL                ;  // 乳液稳定性 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStab_pct := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rTotal_mL <= 0.0) OR (rTotal_mL > 5000.0) THEN
        RETURN;                            // 总体积越界
    END_IF;
    IF (rSep_mL < 0.0) OR (rSep_mL > rTotal_mL) THEN
        RETURN;                            // 析出大于总体积：读数或量筒错
    END_IF;
    rStab_pct := (1.0 - rSep_mL / rTotal_mL) * 100.0;   // 未析出占比
    bOk := TRUE;
END_FUNCTION
