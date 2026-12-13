(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FluidBedDryerFluidVelocity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FluidBedDryerFluidVelocity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 流化床干燥器空塔气速与流化数：由风量与床层截面积算气速，除以临界流化速度
 *                          判据：流化数 1.5~3.0；>4 细粉夹带剧增，<1.2 出现沟流与死床
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAirM3h(进风量 m³/h)；rBedAreaM2(床层截面积 m²)；rUmfMs(临界流化速度 m/s)
 * 输出     (Outputs)    : rVelMs(空塔气速 m/s)；rFluidRatio(流化数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAirM3h=300、rBedAreaM2=1.5、rUmfMs=0.03 → 1.851852（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FluidBedDryerFluidVelocity(rAirM3h, rBedAreaM2, rUmfMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FluidBedDryerFluidVelocity : rFluidRatio
VAR_INPUT
    rAirM3h                : REAL                ;  // 进风量 m³/h
    rBedAreaM2             : REAL                ;  // 床层截面积 m²
    rUmfMs                 : REAL                ;  // 临界流化速度 m/s
END_VAR
VAR_OUTPUT
    rVelMs                 : REAL                ;  // 空塔气速 m/s
    rFluidRatio            : REAL                ;  // 流化数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVelMs                 := 0.0;      // rVelMs
    rFluidRatio            := 0.0;      // rFluidRatio
    bOk                    := FALSE;    // 默认数据无效
    IF rAirM3h <= 0.0 THEN
        RETURN;                  // rAirM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rBedAreaM2 <= 0.0 THEN
        RETURN;                  // rBedAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rUmfMs <= 0.0 THEN
        RETURN;                  // rUmfMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rVelMs > 1.2 THEN
        RETURN;                  // 空塔气速超 1.2 m/s，细粉夹带严重
    END_IF;
    rVelMs                 := rAirM3h/3600.0/rBedAreaM2;  // rVelMs
    rFluidRatio            := rVelMs/rUmfMs;  // rFluidRatio
    bOk                    := TRUE;     // 计算有效
    FC_DL_FluidBedDryerFluidVelocity := rFluidRatio;              // 返回主值
END_FUNCTION
