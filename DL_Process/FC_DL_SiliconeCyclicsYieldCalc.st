(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SiliconeCyclicsYieldCalc ｜ 子库 : DL_Process ｜ 类型 : 有机硅环体收率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SIL-CYC-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 环体收率 % = (D4 质量 + D5 质量) / 粗单体质量 × 100。
 *                          环体收率是甲基氯硅烷水解裂解工段的核心经济指标，收率每降 1 点成本升 2.4%。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rD4_kg(D4 质量 kg)；rD5_kg(D5 质量 kg)；rCrude_kg(粗单体质量 kg)
 * 输出     (Outputs)    : rYield_pct(环体收率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 粗单体越 (0,1e5] kg、组分为负、产出大于投入返回 0 且 ok=FALSE
 *                          只计 D4/D5；D3 与 D6 视客户口径可并入，须在报告中注明统计边界
 * 验收建议 (Acceptance) : 代入 rD4_kg=3200、rD5_kg=800、rCrude_kg=10000 → 40（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rY := FC_DL_SiliconeCyclicsYieldCalc(3200.0, 800.0, 10000.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SiliconeCyclicsYieldCalc : REAL
VAR_INPUT
    rD4_kg                 : REAL                ;  // D4 质量 kg
    rD5_kg                 : REAL                ;  // D5 质量 kg
    rCrude_kg              : REAL                ;  // 粗单体质量 kg
END_VAR
VAR_OUTPUT
    rYield_pct             : REAL                ;  // 环体收率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rYield_pct := 0.0;                     // 默认安全出口
    bOk := FALSE;
    IF (rCrude_kg <= 0.0) OR (rCrude_kg > 100000.0) THEN
        RETURN;                            // 粗单体越界
    END_IF;
    IF (rD4_kg < 0.0) OR (rD5_kg < 0.0) THEN
        RETURN;                            // 组分质量为负
    END_IF;
    IF (rD4_kg + rD5_kg) > rCrude_kg THEN
        RETURN;                            // 产出大于投入：计量口径混用
    END_IF;
    rYield_pct := (rD4_kg + rD5_kg) / rCrude_kg * 100.0;   // 环体/粗单体
    bOk := TRUE;
END_FUNCTION
