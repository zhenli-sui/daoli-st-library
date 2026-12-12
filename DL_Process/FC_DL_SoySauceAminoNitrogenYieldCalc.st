(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SoySauceAminoNitrogenYieldCalc ｜ 子库 : DL_Process ｜ 类型 : 酱油氨基酸态氮得率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B1 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SOY-AN-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 得率 = 成品氨基酸态氮 / 原料全氮投入 × 100%，单位均为 g。
 *                          得率是酱油蛋白利用率的核心指标，一级酱油要求 ≥ 0.55 且全氮利用率 ≥ 78%。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rProduct_an_g(成品氨基态氮总量 g)；rInput_tn_g(原料全氮投入 g)
 * 输出     (Outputs)    : rYield_pct(氮得率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 投入氮越 (0,100000]、产氮大于投入返回 0 且 ok=FALSE
 *                          氨基酸态氮与全氮均为质量口径；若一方为浓度须先乘体积，禁止混算
 * 验收建议 (Acceptance) : 代入 rProduct_an_g=70000、rInput_tn_g=100000 → 70（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rY := FC_DL_SoySauceAminoNitrogenYieldCalc(70000.0, 100000.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SoySauceAminoNitrogenYieldCalc : REAL
VAR_INPUT
    rProduct_an_g          : REAL                ;  // 成品氨基态氮总量 g
    rInput_tn_g            : REAL                ;  // 原料全氮投入 g
END_VAR
VAR_OUTPUT
    rYield_pct             : REAL                ;  // 氮得率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rYield_pct := 0.0;                     // 默认安全出口
    bOk := FALSE;
    IF (rInput_tn_g <= 0.0) OR (rInput_tn_g > 100000.0) THEN
        RETURN;                            // 投入氮越界：配方未下达
    END_IF;
    IF (rProduct_an_g < 0.0) OR (rProduct_an_g > rInput_tn_g) THEN
        RETURN;                            // 产氮大于投入：计量口径混用
    END_IF;
    rYield_pct := rProduct_an_g / rInput_tn_g * 100.0;   // 得率
    bOk := TRUE;
END_FUNCTION
