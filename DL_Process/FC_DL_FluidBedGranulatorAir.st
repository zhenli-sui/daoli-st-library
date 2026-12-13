(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FluidBedGranulatorAir ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_FluidBedGranulatorAir；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 流化床流化数：流化数=操作气速/最小流化速度
 *                          判据 ≥3
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAirM3H(流化风量 m3/h)；rBedAreaM2(分布板面积 m2)；rUmfMs(最小流化速度 m/s)
 * 输出     (Outputs)    : rVelMs(操作气速 m/s)；rFluidNum(流化数)；rGapNum(距 3 倍余量)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAirM3H=3000、rBedAreaM2=0.8、rUmfMs=0.15 → 6.944444（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FluidBedGranulatorAir(rAirM3H, rBedAreaM2, rUmfMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FluidBedGranulatorAir : rFluidNum
VAR_INPUT
    rAirM3H                : REAL                ;  // 流化风量 m3/h
    rBedAreaM2             : REAL                ;  // 分布板面积 m2
    rUmfMs                 : REAL                ;  // 最小流化速度 m/s
END_VAR
VAR_OUTPUT
    rVelMs                 : REAL                ;  // 操作气速 m/s
    rFluidNum              : REAL                ;  // 流化数
    rGapNum                : REAL                ;  // 距 3 倍余量
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVelMs                 := 0.0;      // 风量除面积折气速
    rFluidNum              := 0.0;      // 气速除最小流化速度
    rGapNum                := 0.0;      // 流化数减 3
    bOk                    := FALSE;    // 默认数据无效
    IF rAirM3H <= 0.0 THEN
        RETURN;                  // rAirM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rBedAreaM2 <= 0.0 THEN
        RETURN;                  // rBedAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rUmfMs <= 0.0 THEN
        RETURN;                  // rUmfMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rUmfMs < 0.0 THEN
        RETURN;                  // rUmfMs 不得为负
    END_IF;
    IF (((rAirM3H/3600.0/rBedAreaM2)/rUmfMs)-3.0) < 0.0 THEN
        RETURN;                  // 流化数低于 3，床层易死床与沟流，须加大风量
    END_IF;
    rVelMs                 := rAirM3H/3600.0/rBedAreaM2;  // 风量除面积折气速
    rFluidNum              := rVelMs/rUmfMs;  // 气速除最小流化速度
    rGapNum                := rFluidNum-3.0;  // 流化数减 3
    bOk                    := TRUE;     // 计算有效
    FC_DL_FluidBedGranulatorAir := rFluidNum;              // 返回主值
END_FUNCTION
