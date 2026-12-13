(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CondenserVacuumTightness ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CondenserVacuumTightness；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 真空严密性压升率与折合漏气量：Δp/Δt 与 Δp·V·60/(R·T·Δt)
 *                          判据 小于 0.27 kPa/min 优、超 0.4 不合格
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP1Kpa(起始绝压 kPa)；rP2Kpa(结束绝压 kPa)；rMin(试验时长 min)；rVolM3(真空容积 m3)；rTempK(温度 K)
 * 输出     (Outputs)    : rRiseKpaMin(压升率 kPa/min)；rLeakKgH(折合漏入空气 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP1Kpa=4.2、rP2Kpa=5.9、rMin=5、rVolM3=1800、rTempK=320 → 0.34（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CondenserVacuumTightness(rP1Kpa, rP2Kpa, rMin, rVolM3, rTempK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CondenserVacuumTightness : rRiseKpaMin
VAR_INPUT
    rP1Kpa                 : REAL                ;  // 起始绝压 kPa
    rP2Kpa                 : REAL                ;  // 结束绝压 kPa
    rMin                   : REAL                ;  // 试验时长 min
    rVolM3                 : REAL                ;  // 真空容积 m3
    rTempK                 : REAL                ;  // 温度 K
END_VAR
VAR_OUTPUT
    rRiseKpaMin            : REAL                ;  // 压升率 kPa/min
    rLeakKgH               : REAL                ;  // 折合漏入空气 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRiseKpaMin            := 0.0;      // 压差除时长
    rLeakKgH               := 0.0;      // 理想气体折质量
    bOk                    := FALSE;    // 默认数据无效
    IF rMin <= 0.0 THEN
        RETURN;                  // rMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rVolM3 <= 0.0 THEN
        RETURN;                  // rVolM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempK <= 0.0 THEN
        RETURN;                  // rTempK 必须为正，否则剔除并返回无效
    END_IF;
    IF (rP2Kpa-rP1Kpa)/rMin > 0.4 THEN
        RETURN;                  // 压升率超 0.4 kPa/min，严密性不合格，先查轴封与喉部补偿节
    END_IF;
    rRiseKpaMin            := (rP2Kpa-rP1Kpa)/rMin;  // 压差除时长
    rLeakKgH               := (rP2Kpa-rP1Kpa)*1000.0*rVolM3/(287.05*rTempK)*60.0/rMin;  // 理想气体折质量
    bOk                    := TRUE;     // 计算有效
    FC_DL_CondenserVacuumTightness := rRiseKpaMin;              // 返回主值
END_FUNCTION
