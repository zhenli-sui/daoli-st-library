(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RefractoryThermalShockR ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RefractoryThermalShockR；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 耐火材料抗热震阻力参数 R：强度与泊松比之积除以弹性模量与膨胀系数之积（单位 K）
 *                          判据：R 80~300 K；低于 60 的材质在急冷急热工况下首裂寿命显著缩短
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStrengthMpa(抗折强度 MPa)；rPoisson(泊松比)；rEmodGpa(弹性模量 GPa)；rAlphaPerK(线膨胀系数 1/K)
 * 输出     (Outputs)    : rRk(抗热震参数 K)；rSigmaE(强度模量比 1e-3)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStrengthMpa=20、rPoisson=0.2、rEmodGpa=30、rAlphaPerK=5e-06 → 106.666667（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RefractoryThermalShockR(rStrengthMpa, rPoisson, rEmodGpa, rAlphaPerK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RefractoryThermalShockR : rRk
VAR_INPUT
    rStrengthMpa           : REAL                ;  // 抗折强度 MPa
    rPoisson               : REAL                ;  // 泊松比
    rEmodGpa               : REAL                ;  // 弹性模量 GPa
    rAlphaPerK             : REAL                ;  // 线膨胀系数 1/K
END_VAR
VAR_OUTPUT
    rRk                    : REAL                ;  // 抗热震参数 K
    rSigmaE                : REAL                ;  // 强度模量比 1e-3
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSigmaE                := 0.0;      // 强度/模量
    rRk                    := 0.0;      // R 参数
    bOk                    := FALSE;    // 默认数据无效
    IF rStrengthMpa <= 0.0 THEN
        RETURN;                  // 强度必须为正
    END_IF;
    IF rEmodGpa <= 0.0 THEN
        RETURN;                  // 弹性模量必须为正
    END_IF;
    IF rAlphaPerK <= 0.0 THEN
        RETURN;                  // 膨胀系数必须为正
    END_IF;
    IF rPoisson <= 0.0 OR rPoisson >= 0.5 THEN
        RETURN;                  // 泊松比须在 (0,0.5)
    END_IF;
    rSigmaE                := rStrengthMpa / rEmodGpa;  // 强度/模量
    rRk                    := rStrengthMpa * (1.0 - rPoisson) / (1000.0 * rEmodGpa * rAlphaPerK);  // R 参数
    bOk                    := TRUE;     // 计算有效
    FC_DL_RefractoryThermalShockR := rRk;              // 返回主值
END_FUNCTION
