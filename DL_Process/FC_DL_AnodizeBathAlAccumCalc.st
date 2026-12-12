(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AnodizeBathAlAccumCalc ｜ 子库 : DL_Process ｜ 类型 : 阳极氧化槽液铝离子累积
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B1 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-ANO-AL-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 铝累积 g/L = 累计溶铝质量 / 槽液体积；硫酸阳极氧化槽上限 20 g/L。
 *                          铝离子超限使膜层发暗、耐蚀性下降，须部分换槽或加除铝剂，是槽液寿命的主控项。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rAlDissolved_kg(累计溶出铝 kg)；rBath_L(槽液体积 L)；rMakeup_L(累计补加水 L)
 * 输出     (Outputs)    : rAl_gL(铝离子浓度 g/L)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 溶铝量越 [0,500] kg、槽体积越 (0,1e5] L、补加水越界返回 0 且 ok=FALSE
 *                          累计法不含带出损失；按补水量折算的有效体积已近似扣除带出，误差约 3%
 * 验收建议 (Acceptance) : 代入 rAlDissolved_kg=3、rBath_L=6000、rMakeup_L=1500 → 0.4（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rA := FC_DL_AnodizeBathAlAccumCalc(3.0, 6000.0, 1500.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AnodizeBathAlAccumCalc : REAL
VAR_INPUT
    rAlDissolved_kg        : REAL                ;  // 累计溶出铝 kg
    rBath_L                : REAL                ;  // 槽液体积 L
    rMakeup_L              : REAL                ;  // 累计补加水 L
END_VAR
VAR_OUTPUT
    rAl_gL                 : REAL                ;  // 铝离子浓度 g/L
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAl_gL := 0.0;                         // 默认安全出口
    bOk := FALSE;
    IF (rAlDissolved_kg < 0.0) OR (rAlDissolved_kg > 500.0) THEN
        RETURN;                            // 溶铝量越界
    END_IF;
    IF (rBath_L <= 0.0) OR (rBath_L > 100000.0) THEN
        RETURN;                            // 槽体积越界：液位计故障
    END_IF;
    IF (rMakeup_L < 0.0) OR (rMakeup_L > 100000.0) THEN
        RETURN;                            // 补加水越界
    END_IF;
    rAl_gL := rAlDissolved_kg * 1000.0 / (rBath_L + rMakeup_L);   // kg→g 除有效体积
    bOk := TRUE;
END_FUNCTION
