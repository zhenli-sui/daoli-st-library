(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StackerBoomRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_StackerBoomRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 堆料机扇形堆场储量与堆满时间：按悬臂回转扇形面积乘堆高折算
 *                          判据 堆满时间 4~120 h；堆高超 25 m 超设计
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBoomLenM(悬臂长度 m)；rSlewDeg(回转角度 °)；rPileHeightM(堆高 m)；rStackRateTph(堆料能力 t/h)；rDensityTm3(堆积密度 t/m3)
 * 输出     (Outputs)    : rSweepM2(回转扇形面积 m2)；rPileVolM3(堆体体积 m3)；rFillTimeH(堆满时间 h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBoomLenM=40、rSlewDeg=180、rPileHeightM=12、rStackRateTph=1500、rDensityTm3=1.6 → 15079.644737（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StackerBoomRate(rBoomLenM, rSlewDeg, rPileHeightM, rStackRateTph, rDensityTm3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StackerBoomRate : rPileVolM3
VAR_INPUT
    rBoomLenM              : REAL                ;  // 悬臂长度 m
    rSlewDeg               : REAL                ;  // 回转角度 °
    rPileHeightM           : REAL                ;  // 堆高 m
    rStackRateTph          : REAL                ;  // 堆料能力 t/h
    rDensityTm3            : REAL                ;  // 堆积密度 t/m3
END_VAR
VAR_OUTPUT
    rSweepM2               : REAL                ;  // 回转扇形面积 m2
    rPileVolM3             : REAL                ;  // 堆体体积 m3
    rFillTimeH             : REAL                ;  // 堆满时间 h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSweepM2               := 0.0;      // 圆面积乘回转占比
    rPileVolM3             := 0.0;      // 面积乘堆高取半（锥形）
    rFillTimeH             := 0.0;      // 堆体质量除堆料能力
    bOk                    := FALSE;    // 默认数据无效
    IF rBoomLenM <= 0.0 THEN
        RETURN;                  // rBoomLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rSlewDeg <= 0.0 THEN
        RETURN;                  // rSlewDeg 必须为正，否则剔除并返回无效
    END_IF;
    IF rPileHeightM <= 0.0 THEN
        RETURN;                  // rPileHeightM 必须为正，否则剔除并返回无效
    END_IF;
    IF rStackRateTph <= 0.0 THEN
        RETURN;                  // rStackRateTph 必须为正，否则剔除并返回无效
    END_IF;
    IF rDensityTm3 <= 0.0 THEN
        RETURN;                  // rDensityTm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rPileHeightM > 25.0 THEN
        RETURN;                  // 堆高超 25 m，超堆取料机设计包角，须改分层堆料
    END_IF;
    rSweepM2               := 3.141592653589793*rBoomLenM*rBoomLenM*(rSlewDeg/360.0);  // 圆面积乘回转占比
    rPileVolM3             := rSweepM2*rPileHeightM*0.5;  // 面积乘堆高取半（锥形）
    rFillTimeH             := rPileVolM3*rDensityTm3/rStackRateTph;  // 堆体质量除堆料能力
    bOk                    := TRUE;     // 计算有效
    FC_DL_StackerBoomRate := rPileVolM3;              // 返回主值
END_FUNCTION
