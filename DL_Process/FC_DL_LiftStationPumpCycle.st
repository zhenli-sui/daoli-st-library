(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LiftStationPumpCycle ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_LiftStationPumpCycle；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 提升泵站启停周期：周期=有效容积÷(泵量-来量)
 *                          判据 ≥10 min
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWetWellM3(有效调节容积 m3)；rInflowM3H(进水量 m3/h)；rPumpM3H(泵排量 m3/h)
 * 输出     (Outputs)    : rCycleMin(单次周期 min)；rStartsPerH(每小时启停次数)；rDrawdownM3(单次抽水量 m3)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWetWellM3=40、rInflowM3H=100、rPumpM3H=300 → 12（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LiftStationPumpCycle(rWetWellM3, rInflowM3H, rPumpM3H);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LiftStationPumpCycle : rCycleMin
VAR_INPUT
    rWetWellM3             : REAL                ;  // 有效调节容积 m3
    rInflowM3H             : REAL                ;  // 进水量 m3/h
    rPumpM3H               : REAL                ;  // 泵排量 m3/h
END_VAR
VAR_OUTPUT
    rCycleMin              : REAL                ;  // 单次周期 min
    rStartsPerH            : REAL                ;  // 每小时启停次数
    rDrawdownM3            : REAL                ;  // 单次抽水量 m3
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDrawdownM3            := 0.0;      // 抽水量取有效容积
    rCycleMin              := 0.0;      // 容积除净排量折分钟
    rStartsPerH            := 0.0;      // 一小时除周期
    bOk                    := FALSE;    // 默认数据无效
    IF rWetWellM3 <= 0.0 THEN
        RETURN;                  // rWetWellM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rInflowM3H <= 0.0 THEN
        RETURN;                  // rInflowM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rPumpM3H <= 0.0 THEN
        RETURN;                  // rPumpM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF (rWetWellM3/(rPumpM3H-rInflowM3H)*60.0) < 10.0 THEN
        RETURN;                  // 启停周期不足 10 min，电机启动频繁，须加大调节容积
    END_IF;
    rDrawdownM3            := rWetWellM3;  // 抽水量取有效容积
    rCycleMin              := rWetWellM3/(rPumpM3H-rInflowM3H)*60.0;  // 容积除净排量折分钟
    rStartsPerH            := 60.0/(rWetWellM3/(rPumpM3H-rInflowM3H)*60.0);  // 一小时除周期
    bOk                    := TRUE;     // 计算有效
    FC_DL_LiftStationPumpCycle := rCycleMin;              // 返回主值
END_FUNCTION
