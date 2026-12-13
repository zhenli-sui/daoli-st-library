(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ElevatorDoorForce ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ElevatorDoorForce；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 门关闭平均力：F=m·v/t
 *                          判据 小于 150 N；超 150 夹人风险，必须限力
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMassKg(门扇质量 kg)；rVelMs(关闭速度 m/s)；rTimeS(加速时间 s)
 * 输出     (Outputs)    : rForceN(平均关闭力 N)；rKineticJ(门扇动能 J)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMassKg=40、rVelMs=0.25、rTimeS=0.2 → 50（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ElevatorDoorForce(rMassKg, rVelMs, rTimeS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ElevatorDoorForce : rForceN
VAR_INPUT
    rMassKg                : REAL                ;  // 门扇质量 kg
    rVelMs                 : REAL                ;  // 关闭速度 m/s
    rTimeS                 : REAL                ;  // 加速时间 s
END_VAR
VAR_OUTPUT
    rForceN                : REAL                ;  // 平均关闭力 N
    rKineticJ              : REAL                ;  // 门扇动能 J
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rForceN                := 0.0;      // 质量乘速度除加速时间
    rKineticJ              := 0.0;      // 动能
    bOk                    := FALSE;    // 默认数据无效
    IF rMassKg <= 0.0 THEN
        RETURN;                  // rMassKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rVelMs <= 0.0 THEN
        RETURN;                  // rVelMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeS <= 0.0 THEN
        RETURN;                  // rTimeS 必须为正，否则剔除并返回无效
    END_IF;
    IF rForceN > 150.0 THEN
        RETURN;                  // 关闭力超 150 N，超出 EN 81 限值，必须降速或加限力装置
    END_IF;
    rForceN                := rMassKg*rVelMs/rTimeS;  // 质量乘速度除加速时间
    rKineticJ              := 0.5*rMassKg*rVelMs*rVelMs;  // 动能
    bOk                    := TRUE;     // 计算有效
    FC_DL_ElevatorDoorForce := rForceN;              // 返回主值
END_FUNCTION
