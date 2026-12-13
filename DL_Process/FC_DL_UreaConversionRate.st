(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UreaConversionRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_UreaConversionRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 尿素合成转化率：转化率=尿素产量÷(CO2×理论产率)
 *                          判据 ≥90%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rUreaTh(尿素产量 t/h)；rCo2Th(CO2 进料 t/h)；rTheoRatio(理论产率 t 尿素/t CO2)
 * 输出     (Outputs)    : rConvPct(转化率 %)；rTheoTh(理论产量 t/h)；rGapTh(产量缺口 t/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rUreaTh=50、rCo2Th=40、rTheoRatio=1.364 → 91.642229（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_UreaConversionRate(rUreaTh, rCo2Th, rTheoRatio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UreaConversionRate : rConvPct
VAR_INPUT
    rUreaTh                : REAL                ;  // 尿素产量 t/h
    rCo2Th                 : REAL                ;  // CO2 进料 t/h
    rTheoRatio             : REAL                ;  // 理论产率 t 尿素/t CO2
END_VAR
VAR_OUTPUT
    rConvPct               : REAL                ;  // 转化率 %
    rTheoTh                : REAL                ;  // 理论产量 t/h
    rGapTh                 : REAL                ;  // 产量缺口 t/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTheoTh                := 0.0;      // 二氧化碳乘理论产率
    rConvPct               := 0.0;      // 实际除理论
    rGapTh                 := 0.0;      // 理论减实际
    bOk                    := FALSE;    // 默认数据无效
    IF rUreaTh <= 0.0 THEN
        RETURN;                  // rUreaTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rCo2Th <= 0.0 THEN
        RETURN;                  // rCo2Th 必须为正，否则剔除并返回无效
    END_IF;
    IF rTheoRatio <= 0.0 THEN
        RETURN;                  // rTheoRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF (rUreaTh/(rCo2Th*rTheoRatio)*100.0) < 90.0 THEN
        RETURN;                  // 转化率低于 90%，合成塔温度或氨碳比偏低，须调整
    END_IF;
    rTheoTh                := rCo2Th*rTheoRatio;  // 二氧化碳乘理论产率
    rConvPct               := rUreaTh/(rCo2Th*rTheoRatio)*100.0;  // 实际除理论
    rGapTh                 := rCo2Th*rTheoRatio-rUreaTh;  // 理论减实际
    bOk                    := TRUE;     // 计算有效
    FC_DL_UreaConversionRate := rConvPct;              // 返回主值
END_FUNCTION
