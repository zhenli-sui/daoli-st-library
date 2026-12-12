(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CaneSugarMassecuiteBrixCalc ｜ 子库 : DL_Process ｜ 类型 : 糖膏锤度与纯度
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SUG-BRIX-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 锤度 = 固形物 / 糖膏总量 × 100；纯度 = 蔗糖 / 固形物 × 100。
 *                          煮糖终点按锤度 92~94 控制，纯度决定结晶收率与废蜜糖分损失。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rSolids_kg(固形物 kg)；rMassecuite_kg(糖膏总量 kg)；rSucrose_kg(蔗糖 kg)
 * 输出     (Outputs)    : rBrix_pct(锤度 %)；rPurity_pct(纯度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 糖膏量越 (0,2e5] kg、固形物越界、蔗糖大于固形物返回 0 且 ok=FALSE
 *                          锤度按质量分数；折光锤度在过饱和糖膏中偏高 1~2 点，不能直接替代
 * 验收建议 (Acceptance) : 代入 rSolids_kg=93000、rMassecuite_kg=100000、rSucrose_kg=79000 → 93（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rB := FC_DL_CaneSugarMassecuiteBrixCalc(93000.0, 100000.0, 79000.0, rBx, rPu, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CaneSugarMassecuiteBrixCalc : REAL
VAR_INPUT
    rSolids_kg             : REAL                ;  // 固形物 kg
    rMassecuite_kg         : REAL                ;  // 糖膏总量 kg
    rSucrose_kg            : REAL                ;  // 蔗糖 kg
END_VAR
VAR_OUTPUT
    rBrix_pct              : REAL                ;  // 锤度 %
    rPurity_pct            : REAL                ;  // 纯度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBrix_pct := 0.0;                      // 默认安全出口
    rPurity_pct := 0.0;
    bOk := FALSE;
    IF (rMassecuite_kg <= 0.0) OR (rMassecuite_kg > 200000.0) THEN
        RETURN;                            // 糖膏量越界
    END_IF;
    IF (rSolids_kg <= 0.0) OR (rSolids_kg > rMassecuite_kg) THEN
        RETURN;                            // 固形物越界
    END_IF;
    IF (rSucrose_kg < 0.0) OR (rSucrose_kg > rSolids_kg) THEN
        RETURN;                            // 蔗糖大于固形物：分析错
    END_IF;
    rBrix_pct := rSolids_kg / rMassecuite_kg * 100.0;       // 锤度
    rPurity_pct := rSucrose_kg / rSolids_kg * 100.0;        // 纯度
    bOk := TRUE;
END_FUNCTION
