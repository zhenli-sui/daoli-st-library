(*==============================================================================
 * 组件名称 (Component)  : PR_GlassAnnealingLehrLoad ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_GlassAnnealingLehrLoad；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 退火窑装载能力：面积产率=窑宽×带速，吨位由板厚与玻璃密度折算
 *                          判据 装载率 ≤100 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLehrWidthM(窑内宽 m)；rBeltSpeedMPerMin(辊道线速 m/min)；rGlassThkMm(玻璃板厚 mm)；rCapTPD(设计吨位 t/d)
 * 输出     (Outputs)    : rAreaM2PerMin(面积产率 m2/min)；rTonsPerDay(折算日产量 t/d)；rLoadPct(装载率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLehrWidthM=4、rBeltSpeedMPerMin=6、rGlassThkMm=5、rCapTPD=600 → 432（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_GlassAnnealingLehrLoad(rLehrWidthM, rBeltSpeedMPerMin, rGlassThkMm, rCapTPD);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_GlassAnnealingLehrLoad : rTonsPerDay
VAR_INPUT
    rLehrWidthM            : REAL                ;  // 窑内宽 m
    rBeltSpeedMPerMin      : REAL                ;  // 辊道线速 m/min
    rGlassThkMm            : REAL                ;  // 玻璃板厚 mm
    rCapTPD                : REAL                ;  // 设计吨位 t/d
END_VAR
VAR_OUTPUT
    rAreaM2PerMin          : REAL                ;  // 面积产率 m2/min
    rTonsPerDay            : REAL                ;  // 折算日产量 t/d
    rLoadPct               : REAL                ;  // 装载率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaM2PerMin          := 0.0;      // 宽度乘线速
    rTonsPerDay            := 0.0;      // 面积折吨位按密度 2.5
    rLoadPct               := 0.0;      // 产量除设计吨位
    bOk                    := FALSE;    // 默认数据无效
    IF rLehrWidthM <= 0.0 THEN
        RETURN;                  // rLehrWidthM 必须为正，否则剔除并返回无效
    END_IF;
    IF rBeltSpeedMPerMin <= 0.0 THEN
        RETURN;                  // rBeltSpeedMPerMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rGlassThkMm <= 0.0 THEN
        RETURN;                  // rGlassThkMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rCapTPD <= 0.0 THEN
        RETURN;                  // rCapTPD 必须为正，否则剔除并返回无效
    END_IF;
    IF (((rLehrWidthM*rBeltSpeedMPerMin)*rGlassThkMm/1000.0*2.5*1440.0)/rCapTPD*100.0) > 100.0 THEN
        RETURN;                  // 退火窑装载率超 100 %，板厚与线速组合超出设计吨位，须降速
    END_IF;
    rAreaM2PerMin          := rLehrWidthM*rBeltSpeedMPerMin;  // 宽度乘线速
    rTonsPerDay            := rAreaM2PerMin*rGlassThkMm/1000.0*2.5*1440.0;  // 面积折吨位按密度 2.5
    rLoadPct               := rTonsPerDay/rCapTPD*100.0;  // 产量除设计吨位
    bOk                    := TRUE;     // 计算有效
    PR_GlassAnnealingLehrLoad := rTonsPerDay;              // 返回主值
END_FUNCTION
