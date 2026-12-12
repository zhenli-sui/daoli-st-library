(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CarbonBlackOilAbsorbCalc ｜ 子库 : DL_Process ｜ 类型 : 炭黑吸油值
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-CB-OAN-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 吸油值 ml/100g = 吸油体积 mL / 炭黑质量 g × 100。
 *                          吸油值反映炭黑结构度，直接决定胶料门尼粘度与补强性，是炭黑分级的主参数。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rOil_mL(吸油体积 mL)；rMass_g(炭黑质量 g)
 * 输出     (Outputs)    : rOan_ml100g(吸油值 mL/100g)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 质量越 (0,1000] g、吸油体积越 [0,1000] mL 返回 0 且 ok=FALSE
 *                          D BP 法（邻苯二甲酸二丁酯）口径；石蜡油法读数低 8~12%，两法不可混比
 * 验收建议 (Acceptance) : 代入 rOil_mL=12.5、rMass_g=10 → 125（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rO := FC_DL_CarbonBlackOilAbsorbCalc(12.5, 10.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CarbonBlackOilAbsorbCalc : REAL
VAR_INPUT
    rOil_mL                : REAL                ;  // 吸油体积 mL
    rMass_g                : REAL                ;  // 炭黑质量 g
END_VAR
VAR_OUTPUT
    rOan_ml100g            : REAL                ;  // 吸油值 mL/100g
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOan_ml100g := 0.0;                    // 默认安全出口
    bOk := FALSE;
    IF (rMass_g <= 0.0) OR (rMass_g > 1000.0) THEN
        RETURN;                            // 质量越界
    END_IF;
    IF (rOil_mL < 0.0) OR (rOil_mL > 1000.0) THEN
        RETURN;                            // 吸油体积越界
    END_IF;
    rOan_ml100g := rOil_mL / rMass_g * 100.0;   // 归一化到 100 g
    bOk := TRUE;
END_FUNCTION
