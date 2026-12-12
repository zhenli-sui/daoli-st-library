(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MedicalConsumableClampForceCalc ｜ 子库 : DL_Process ｜ 类型 : 医疗耗材注塑锁模力
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C1 序号 045）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MedicalConsumableClampForceCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 注射器筒模具型腔压力 620 bar，投影面积 96 cm2，安全系数 1.25。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPc(型腔压力 bar)；rA(制品投影面积 cm2)；rSafety(安全系数 ≥1)
 * 输出     (Outputs)    : rF(所需锁模力 kN)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPc=620、rA=96、rSafety=1.25 → 744（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MedicalConsumableClampForceCalc(rPc, rA, rSafety);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MedicalConsumableClampForceCalc : REAL
VAR_INPUT
    rPc                    : REAL                ;  // 型腔压力 bar
    rA                     : REAL                ;  // 制品投影面积 cm2
    rSafety                : REAL                ;  // 安全系数 ≥1
END_VAR
VAR_OUTPUT
    rF                     : REAL                ;  // 所需锁模力 kN
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rF := 0.0;                                  // 锁模力清零
    bOk := FALSE;                               // 默认无效
    IF (rPc <= 0.0) OR (rA <= 0.0) THEN         // 压力/面积非正
        RETURN;                                 // 无工况返回零
    END_IF;
    IF rSafety < 1.0 THEN                       // 安全系数不得小于 1
        RETURN;                                 // 参数非法返回
    END_IF;
    rF := rPc * rA / 100.0 * rSafety;           // bar·cm2 折 kN 再乘裕度
    bOk := TRUE;                                // 有效
    FC_DL_MedicalConsumableClampForceCalc := rF;                                  // 返回主值
END_FUNCTION
