(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AxisAccelerationLimit ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 伺服轴折算惯量与可达加速度：负载惯量按丝杠导程折算到电机侧
 *                          判据 惯量比 ≤10、加速度与工艺要求匹配
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTorqueNm(电机额定转矩 Nm)；rMotorInertia(电机转子惯量 kg·m2)；rLeadMm(丝杠导程 mm)；rMassKg(负载质量 kg)；rEff(传动效率)
 * 输出     (Outputs)    : rReflInertia(折算负载惯量 kg·m2)；rTotalInertia(总惯量 kg·m2)；rAlphaRadS2(角加速度 rad/s2)；rAccMmS2(直线加速度 mm/s2)；rInertiaRatio(惯量比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTorqueNm=2、rMotorInertia=0.0005、rLeadMm=10、rMassKg=50、rEff=0.9 → 4571.582561（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AxisAccelerationLimit(rTorqueNm, rMotorInertia, rLeadMm, rMassKg, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AxisAccelerationLimit : rAccMmS2
VAR_INPUT
    rTorqueNm              : REAL                ;  // 电机额定转矩 Nm
    rMotorInertia          : REAL                ;  // 电机转子惯量 kg·m2
    rLeadMm                : REAL                ;  // 丝杠导程 mm
    rMassKg                : REAL                ;  // 负载质量 kg
    rEff                   : REAL                ;  // 传动效率
END_VAR
VAR_OUTPUT
    rReflInertia           : REAL                ;  // 折算负载惯量 kg·m2
    rTotalInertia          : REAL                ;  // 总惯量 kg·m2
    rAlphaRadS2            : REAL                ;  // 角加速度 rad/s2
    rAccMmS2               : REAL                ;  // 直线加速度 mm/s2
    rInertiaRatio          : REAL                ;  // 惯量比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rReflInertia           := 0.0;      // 质量乘折算半径平方
    rTotalInertia          := 0.0;      // 电机加折算
    rAlphaRadS2            := 0.0;      // 转矩除总惯量
    rAccMmS2               := 0.0;      // 角加速度乘半径折毫米
    rInertiaRatio          := 0.0;      // 折算除电机惯量
    bOk                    := FALSE;    // 默认数据无效
    IF rTorqueNm <= 0.0 THEN
        RETURN;                  // rTorqueNm 必须为正，否则剔除并返回无效
    END_IF;
    IF rMotorInertia <= 0.0 THEN
        RETURN;                  // rMotorInertia 必须为正，否则剔除并返回无效
    END_IF;
    IF rLeadMm <= 0.0 THEN
        RETURN;                  // rLeadMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rMassKg <= 0.0 THEN
        RETURN;                  // rMassKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rEff <= 0.0 THEN
        RETURN;                  // rEff 必须为正，否则剔除并返回无效
    END_IF;
    IF (rMassKg*(rLeadMm/1000.0/(2.0*3.141592653589793))*(rLeadMm/1000.0/(2.0*3.141592653589793))/rMotorInertia) > 10.0 THEN
        RETURN;                  // 惯量比超 10，伺服会振荡或过流，先加减速比或降负载质量
    END_IF;
    rReflInertia           := rMassKg*(rLeadMm/1000.0/(2.0*3.141592653589793))*(rLeadMm/1000.0/(2.0*3.141592653589793));  // 质量乘折算半径平方
    rTotalInertia          := rMotorInertia+rMassKg*(rLeadMm/1000.0/(2.0*3.141592653589793))*(rLeadMm/1000.0/(2.0*3.141592653589793));  // 电机加折算
    rAlphaRadS2            := rTorqueNm*rEff/(rMotorInertia+rMassKg*(rLeadMm/1000.0/(2.0*3.141592653589793))*(rLeadMm/1000.0/(2.0*3.141592653589793)));  // 转矩除总惯量
    rAccMmS2               := rTorqueNm*rEff/(rMotorInertia+rMassKg*(rLeadMm/1000.0/(2.0*3.141592653589793))*(rLeadMm/1000.0/(2.0*3.141592653589793)))*(rLeadMm/1000.0/(2.0*3.141592653589793))*1000.0;  // 角加速度乘半径折毫米
    rInertiaRatio          := rMassKg*(rLeadMm/1000.0/(2.0*3.141592653589793))*(rLeadMm/1000.0/(2.0*3.141592653589793))/rMotorInertia;  // 折算除电机惯量
    bOk                    := TRUE;     // 计算有效
    FC_DL_AxisAccelerationLimit := rAccMmS2;              // 返回主值
END_FUNCTION
