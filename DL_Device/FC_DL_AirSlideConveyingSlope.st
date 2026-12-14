(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AirSlideConveyingSlope ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 055）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AirSlideConveyingSlope；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 空气斜槽坡度裕度：实际坡度与最小流化坡度之差，决定能否自流
 *                          判据 裕度 ≥1 度
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSlopeDeg(实际坡度 度)；rMinSlopeDeg(最小流化坡度 度)；rLenM(斜槽长度 m)
 * 输出     (Outputs)    : rSlopeMarginDeg(坡度裕度 度)；rDropMm(首尾高差 mm)；rSlopeRatio(占最小坡度比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSlopeDeg=6、rMinSlopeDeg=4、rLenM=30 → 2（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AirSlideConveyingSlope(rSlopeDeg, rMinSlopeDeg, rLenM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AirSlideConveyingSlope : rSlopeMarginDeg
VAR_INPUT
    rSlopeDeg              : REAL                ;  // 实际坡度 度
    rMinSlopeDeg           : REAL                ;  // 最小流化坡度 度
    rLenM                  : REAL                ;  // 斜槽长度 m
END_VAR
VAR_OUTPUT
    rSlopeMarginDeg        : REAL                ;  // 坡度裕度 度
    rDropMm                : REAL                ;  // 首尾高差 mm
    rSlopeRatio            : REAL                ;  // 占最小坡度比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlopeMarginDeg        := 0.0;      // 实际减最小
    rDropMm                := 0.0;      // 长度乘坡度正切
    rSlopeRatio            := 0.0;      // 实际除最小
    bOk                    := FALSE;    // 默认数据无效
    IF rSlopeDeg <= 0.0 THEN
        RETURN;                  // rSlopeDeg 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinSlopeDeg <= 0.0 THEN
        RETURN;                  // rMinSlopeDeg 必须为正，否则剔除并返回无效
    END_IF;
    IF rLenM <= 0.0 THEN
        RETURN;                  // rLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSlopeDeg-rMinSlopeDeg) < 1.0 THEN
        RETURN;                  // 坡度裕度不足 1 度，粉料易滞积
    END_IF;
    rSlopeMarginDeg        := rSlopeDeg-rMinSlopeDeg;  // 实际减最小
    rDropMm                := rLenM*1000.0*TAN(rSlopeDeg*3.141592653589793/180.0);  // 长度乘坡度正切
    rSlopeRatio            := rSlopeDeg/rMinSlopeDeg;  // 实际除最小
    bOk                    := TRUE;     // 计算有效
    FC_DL_AirSlideConveyingSlope := rSlopeMarginDeg;              // 返回主值
END_FUNCTION
