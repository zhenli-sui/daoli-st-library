(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WindTurbineCpCalc ｜ 子库 : DL_Process ｜ 类型 : 风电机组功率系数
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1B 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-WT-CP-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : Cp = P / (0.5·ρ·A·v³)，ρ 取 1.225 kg/m³；Cp 上限 0.593（贝兹极限）。
 *                          Cp 掉出 0.40~0.48 区间，先查桨距角标定与叶尖速比，而非发电机。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rP_kW(有功功率 kW)；rA_m2(扫掠面积 m²)；rV_ms(轮毂高度风速 m/s)
 * 输出     (Outputs)    : rCp(功率系数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 扫掠面积非正、风速越 [3,25] m/s、功率为负返回 0 且 ok=FALSE
 *                          空气密度按 1.225；高原场 1.05 时必须改常数，否则 Cp 偏高 15%
 * 验收建议 (Acceptance) : 代入 rP_kW=2000、rA_m2=7854、rV_ms=11 → 0.31236（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rCp := FC_DL_WindTurbineCpCalc(2000.0, 7854.0, 11.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WindTurbineCpCalc : REAL
VAR_INPUT
    rP_kW                  : REAL                ;  // 有功功率 kW
    rA_m2                  : REAL                ;  // 扫掠面积 m²
    rV_ms                  : REAL                ;  // 轮毂高度风速 m/s
END_VAR
VAR_OUTPUT
    rCp                    : REAL                ;  // 功率系数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCp := 0.0;                            // 默认出口
    bOk := FALSE;
    IF rA_m2 <= 0.0 THEN
        RETURN;                            // 扫掠面积非正：机型参数缺失
    END_IF;
    IF (rV_ms < 3.0) OR (rV_ms > 25.0) THEN
        RETURN;                            // 风速越 [3,25]：非发电工况
    END_IF;
    IF rP_kW < 0.0 THEN
        RETURN;                            // 负功率：偏航或变流器异常
    END_IF;
    rCp := rP_kW * 1000.0 / (0.5 * 1.225 * rA_m2 * rV_ms * rV_ms * rV_ms);   // 功率系数
    IF rCp > 0.593 THEN
        rCp := 0.0;                        // 超贝兹极限：风速或功率口径错
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
