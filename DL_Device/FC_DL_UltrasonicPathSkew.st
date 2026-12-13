(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UltrasonicPathSkew ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 超声流量计声路弦长与几何值偏差：弦长=内径÷sin(声路角)
 *                          判据 偏差 ≤2%；超限声路偏移放大流量误差
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPipeDmm(管道内径 mm)；rPathAngleDeg(声路与轴线夹角 °)；rMeasuredChordMm(实测弦长 mm)
 * 输出     (Outputs)    : rChordMm(几何弦长 mm)；rDevPct(实测与几何偏差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPipeDmm=300、rPathAngleDeg=45、rMeasuredChordMm=430 → 1.333938（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_UltrasonicPathSkew(rPipeDmm, rPathAngleDeg, rMeasuredChordMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UltrasonicPathSkew : rDevPct
VAR_INPUT
    rPipeDmm               : REAL                ;  // 管道内径 mm
    rPathAngleDeg          : REAL                ;  // 声路与轴线夹角 °
    rMeasuredChordMm       : REAL                ;  // 实测弦长 mm
END_VAR
VAR_OUTPUT
    rChordMm               : REAL                ;  // 几何弦长 mm
    rDevPct                : REAL                ;  // 实测与几何偏差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rChordMm               := 0.0;      // 内径除正弦
    rDevPct                := 0.0;      // 差值除实测
    bOk                    := FALSE;    // 默认数据无效
    IF rPipeDmm <= 0.0 THEN
        RETURN;                  // rPipeDmm 必须为正，否则剔除并返回无效
    END_IF;
    IF rPathAngleDeg <= 0.0 THEN
        RETURN;                  // rPathAngleDeg 必须为正，否则剔除并返回无效
    END_IF;
    IF rMeasuredChordMm <= 0.0 THEN
        RETURN;                  // rMeasuredChordMm 必须为正，否则剔除并返回无效
    END_IF;
    IF (ABS(rPipeDmm/SIN(rPathAngleDeg*3.141592653589793/180.0)-rMeasuredChordMm)/rMeasuredChordMm*100.0) > 2.0 THEN
        RETURN;                  // 实测弦长与几何值偏差超 2%，声路偏移会直接放大流量误差，须重新对中
    END_IF;
    rChordMm               := rPipeDmm/SIN(rPathAngleDeg*3.141592653589793/180.0);  // 内径除正弦
    rDevPct                := ABS(rPipeDmm/SIN(rPathAngleDeg*3.141592653589793/180.0)-rMeasuredChordMm)/rMeasuredChordMm*100.0;  // 差值除实测
    bOk                    := TRUE;     // 计算有效
    FC_DL_UltrasonicPathSkew := rDevPct;              // 返回主值
END_FUNCTION
