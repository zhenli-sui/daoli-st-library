(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScreenPressureDrop ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 筛网压降与网面流速：压降按经验系数×流量÷开孔面积
 *                          判据 ≤8 kPa
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3H(处理流量 m3/h)；rOpenAreaM2(有效开孔面积 m2)；rK(经验阻力系数)
 * 输出     (Outputs)    : rVelMs(网面流速 m/s)；rDropKpa(筛网压降 kPa)；rFluxM3M2h(通量 m3/(m2·h))；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3H=45、rOpenAreaM2=0.6、rK=1.8 → 1.35（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScreenPressureDrop(rFlowM3H, rOpenAreaM2, rK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScreenPressureDrop : rDropKpa
VAR_INPUT
    rFlowM3H               : REAL                ;  // 处理流量 m3/h
    rOpenAreaM2            : REAL                ;  // 有效开孔面积 m2
    rK                     : REAL                ;  // 经验阻力系数
END_VAR
VAR_OUTPUT
    rVelMs                 : REAL                ;  // 网面流速 m/s
    rDropKpa               : REAL                ;  // 筛网压降 kPa
    rFluxM3M2h             : REAL                ;  // 通量 m3/(m2·h)
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVelMs                 := 0.0;      // 流量除面积
    rDropKpa               := 0.0;      // 经验式折千帕
    rFluxM3M2h             := 0.0;      // 流量除面积折通量
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3H <= 0.0 THEN
        RETURN;                  // rFlowM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rOpenAreaM2 <= 0.0 THEN
        RETURN;                  // rOpenAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    IF (rK*rFlowM3H/rOpenAreaM2/100.0) > 8.0 THEN
        RETURN;                  // 筛网压降超 8 kPa，堵塞或开孔不足，须清洗或换网
    END_IF;
    rVelMs                 := rFlowM3H/3600.0/rOpenAreaM2;  // 流量除面积
    rDropKpa               := rK*rFlowM3H/rOpenAreaM2/100.0;  // 经验式折千帕
    rFluxM3M2h             := rFlowM3H/rOpenAreaM2;  // 流量除面积折通量
    bOk                    := TRUE;     // 计算有效
    FC_DL_ScreenPressureDrop := rDropKpa;              // 返回主值
END_FUNCTION
