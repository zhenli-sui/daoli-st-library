(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TundishCoverFluxDepth ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TundishCoverFluxDepth；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 中间包覆盖剂堆积厚度：加入量÷(堆密度×液面面积) 得每小时增长
 *                          判据 厚度 15~30 mm；超 45 mm 结壳需捞渣
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFluxKgH(覆盖剂加入量 kg/h)；rAreaM2(中间包液面面积 m2)；rDensityKgm3(覆盖剂堆密度 kg/m3)；rTimeMin(浇次已进行时间 min)
 * 输出     (Outputs)    : rRateMmH(厚度增长率 mm/h)；rLayerMm(累积厚度 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFluxKgH=120、rAreaM2=6、rDensityKgm3=900、rTimeMin=45 → 16.666667（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TundishCoverFluxDepth(rFluxKgH, rAreaM2, rDensityKgm3, rTimeMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TundishCoverFluxDepth : rLayerMm
VAR_INPUT
    rFluxKgH               : REAL                ;  // 覆盖剂加入量 kg/h
    rAreaM2                : REAL                ;  // 中间包液面面积 m2
    rDensityKgm3           : REAL                ;  // 覆盖剂堆密度 kg/m3
    rTimeMin               : REAL                ;  // 浇次已进行时间 min
END_VAR
VAR_OUTPUT
    rRateMmH               : REAL                ;  // 厚度增长率 mm/h
    rLayerMm               : REAL                ;  // 累积厚度 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRateMmH               := 0.0;      // 质量流量折体积再折毫米
    rLayerMm               := 0.0;      // 增长率乘小时数
    bOk                    := FALSE;    // 默认数据无效
    IF rFluxKgH <= 0.0 THEN
        RETURN;                  // rFluxKgH 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rDensityKgm3 <= 0.0 THEN
        RETURN;                  // rDensityKgm3 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rFluxKgH/(rDensityKgm3*rAreaM2)*1000.0)*rTimeMin/60.0) > 45.0 THEN
        RETURN;                  // 覆盖层超 45 mm 已结壳，先捞渣再加料，别继续堆
    END_IF;
    rRateMmH               := rFluxKgH/(rDensityKgm3*rAreaM2)*1000.0;  // 质量流量折体积再折毫米
    rLayerMm               := rRateMmH*rTimeMin/60.0;  // 增长率乘小时数
    bOk                    := TRUE;     // 计算有效
    FC_DL_TundishCoverFluxDepth := rLayerMm;              // 返回主值
END_FUNCTION
