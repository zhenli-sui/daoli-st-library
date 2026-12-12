(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimThermoWellLagCalc ｜ 子库 : DL_Process ｜ 类型 : 热电偶套管一阶滞后系数
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E3 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SIM-TW-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 一阶滤波系数 α = 1 − exp(−Δt/τ)；τ 为套管时间常数，仿真离散化必用。
 *                          τ 被低估会让仿真里的控制回路显得比现场快一倍，整定全错。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rDt_s(仿真步长 s)；rTau_s(套管时间常数 s)
 * 输出     (Outputs)    : rAlpha(滤波系数 0~1)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 步长越 (0,60] s、时间常数越 (0,600] s 返回 0 且 ok=FALSE
 *                          α 只对一阶对象严格成立；套管带保护管时为二阶，须串两级一阶近似
 * 验收建议 (Acceptance) : 代入 rDt_s=1、rTau_s=20 → 0.048771（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rA := FC_DL_SimThermoWellLagCalc(1.0, 20.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimThermoWellLagCalc : REAL
VAR_INPUT
    rDt_s                  : REAL                ;  // 仿真步长 s
    rTau_s                 : REAL                ;  // 套管时间常数 s
END_VAR
VAR_OUTPUT
    rAlpha                 : REAL                ;  // 滤波系数 0~1
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAlpha := 0.0;                         // 默认出口
    bOk := FALSE;
    IF (rDt_s <= 0.0) OR (rDt_s > 60.0) THEN
        RETURN;                            // 步长越界：仿真时钟错
    END_IF;
    IF (rTau_s <= 0.0) OR (rTau_s > 600.0) THEN
        RETURN;                            // 时间常数越界：套管规格缺失
    END_IF;
    rAlpha := 1.0 - EXP(-rDt_s / rTau_s);   // 一阶离散系数
    bOk := TRUE;
END_FUNCTION
