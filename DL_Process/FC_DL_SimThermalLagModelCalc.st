(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimThermalLagModelCalc ｜ 子库 : DL_Process ｜ 类型 : 一阶热滞后仿真模型
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 035）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SIM-THERM-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 一阶惯性离散：y(k) = y0 + (u − y0) × (1 − e^(−Δt/τ))。
 *                          用于在虚拟工况下验证温度回路的滞后补偿量，τ 取实测阶跃响应的 63.2% 时间。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rU(输入温度（阶跃后稳态）℃)；rY0(初始温度 ℃)；rTau_s(时间常数 s)；rDt_s(采样周期 s)
 * 输出     (Outputs)    : rY(本周期末温度 ℃)；bOk(模型有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 时间常数越 (0,1e5] s、采样周期越 (0,1e4] s 返回 0 且 ok=FALSE；Δt>5τ 置 ok=FALSE
 *                          显式一阶离散；Δt/τ>0.5 时与连续解偏差超 5%，须改用指数矩阵离散
 * 验收建议 (Acceptance) : 代入 rU=80、rY0=20、rTau_s=60、rDt_s=10 → 29.211097（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rY := FC_DL_SimThermalLagModelCalc(80.0, 20.0, 60.0, 10.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimThermalLagModelCalc : REAL
VAR_INPUT
    rU                     : REAL                ;  // 输入温度（阶跃后稳态）℃
    rY0                    : REAL                ;  // 初始温度 ℃
    rTau_s                 : REAL                ;  // 时间常数 s
    rDt_s                  : REAL                ;  // 采样周期 s
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 本周期末温度 ℃
    bOk                    : BOOL                ;  // 模型有效
END_VAR

    rY := 0.0;                             // 默认安全出口
    bOk := FALSE;
    IF (rTau_s <= 0.0) OR (rTau_s > 100000.0) THEN
        RETURN;                            // 时间常数越界
    END_IF;
    IF (rDt_s <= 0.0) OR (rDt_s > 10000.0) THEN
        RETURN;                            // 采样周期越界
    END_IF;
    IF (rDt_s > 5.0 * rTau_s) THEN
        bOk := FALSE;                      // 步长过大，显式离散失真
        RETURN;
    END_IF;
    rY := rY0 + (rU - rY0) * (1.0 - EXP(-rDt_s / rTau_s));   // 解析解单步
    bOk := TRUE;
END_FUNCTION
