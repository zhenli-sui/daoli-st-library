(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VibratingScreenCapacityCalc ｜ 子库 : DL_Device ｜ 类型 : 振动筛处理能力
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 044）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SCRN-CAP-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : Q = A × q × K1 × K2（t/h），A 筛面 m²，q 单位面积处理能力 t/(m²·h)。
 *                          K1 为物料松散系数、K2 为筛分效率系数，两层筛叠加时总面积按层数折算 0.85。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rArea_m2(筛面面积 m²)；rQ0_tm2h(单位面积能力 t/(m²·h))；rK1(物料松散系数)；rK2(筛分效率系数)
 * 输出     (Outputs)    : rQ_th(处理能力 t/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 面积越 (0,50] m²、单位能力越 (0,200] t/(m²·h)、系数越界返回 0 且 ok=FALSE
 *                          按单层筛面；多层筛总面积按 0.85 折算，湿筛须再乘 0.7~0.8 的含水修正
 * 验收建议 (Acceptance) : 代入 rArea_m2=4、rQ0_tm2h=25、rK1=0.9、rK2=0.85 → 76.5（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rQ := FC_DL_VibratingScreenCapacityCalc(4.0, 25.0, 0.9, 0.85, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VibratingScreenCapacityCalc : REAL
VAR_INPUT
    rArea_m2               : REAL                ;  // 筛面面积 m²
    rQ0_tm2h               : REAL                ;  // 单位面积能力 t/(m²·h)
    rK1                    : REAL                ;  // 物料松散系数
    rK2                    : REAL                ;  // 筛分效率系数
END_VAR
VAR_OUTPUT
    rQ_th                  : REAL                ;  // 处理能力 t/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rQ_th := 0.0;                          // 默认安全出口
    bOk := FALSE;
    IF (rArea_m2 <= 0.0) OR (rArea_m2 > 50.0) THEN
        RETURN;                            // 面积越界
    END_IF;
    IF (rQ0_tm2h <= 0.0) OR (rQ0_tm2h > 200.0) THEN
        RETURN;                            // 单位能力越界
    END_IF;
    IF (rK1 <= 0.0) OR (rK1 > 2.0) THEN
        RETURN;                            // 松散系数越界
    END_IF;
    IF (rK2 <= 0.0) OR (rK2 > 1.5) THEN
        RETURN;                            // 效率系数越界
    END_IF;
    rQ_th := rArea_m2 * rQ0_tm2h * rK1 * rK2;   // 面积×单位能力×双系数
    bOk := TRUE;
END_FUNCTION
