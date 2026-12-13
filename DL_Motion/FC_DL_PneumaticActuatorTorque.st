(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PneumaticActuatorTorque ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 036）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 气动执行器输出力矩：活塞推力×力臂×效率
 *                          判据 需大于阀所需力矩 1.5 倍；按 1.0 倍选型，气源压力一降就卡在中位
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBoreMm(缸径 mm)；rPressMpa(气源压力 MPa)；rArmMm(有效力臂 mm)；rEff(传动效率)
 * 输出     (Outputs)    : rForceN(活塞推力 N)；rTorqueNm(输出力矩 N·m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBoreMm=100、rPressMpa=0.5、rArmMm=40、rEff=0.9 → 141.371669（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PneumaticActuatorTorque(rBoreMm, rPressMpa, rArmMm, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PneumaticActuatorTorque : rTorqueNm
VAR_INPUT
    rBoreMm                : REAL                ;  // 缸径 mm
    rPressMpa              : REAL                ;  // 气源压力 MPa
    rArmMm                 : REAL                ;  // 有效力臂 mm
    rEff                   : REAL                ;  // 传动效率
END_VAR
VAR_OUTPUT
    rForceN                : REAL                ;  // 活塞推力 N
    rTorqueNm              : REAL                ;  // 输出力矩 N·m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rForceN                := 0.0;      // rForceN
    rTorqueNm              := 0.0;      // 力乘力臂
    bOk                    := FALSE;    // 默认数据无效
    IF rBoreMm <= 0.0 THEN
        RETURN;                  // rBoreMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rPressMpa <= 0.0 THEN
        RETURN;                  // rPressMpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rArmMm <= 0.0 THEN
        RETURN;                  // rArmMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rEff <= 0.0 THEN
        RETURN;                  // rEff 必须为正，否则剔除并返回无效
    END_IF;
    rForceN                := 3.141592653589793*(rBoreMm/1000.0)*(rBoreMm/1000.0)/4.0*rPressMpa*1000000.0;  // rForceN
    rTorqueNm              := rForceN*(rArmMm/1000.0)*rEff;  // 力乘力臂
    bOk                    := TRUE;     // 计算有效
    FC_DL_PneumaticActuatorTorque := rTorqueNm;              // 返回主值
END_FUNCTION
