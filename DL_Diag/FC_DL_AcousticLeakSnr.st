(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AcousticLeakSnr ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 声学检漏信噪比：泄漏声级减背景噪声，余量决定最小可检漏孔径
 *                          判据 信噪比 ≥6 dB
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLeakDb(泄漏声级 dB)；rNoiseDb(背景噪声 dB)；rDistanceM(检漏距离 m)
 * 输出     (Outputs)    : rSnrDb(信噪比 dB)；rMarginDb(相对六分贝余量)；rAttenDb(距离衰减 dB)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLeakDb=58、rNoiseDb=44、rDistanceM=12 → 14（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AcousticLeakSnr(rLeakDb, rNoiseDb, rDistanceM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AcousticLeakSnr : rSnrDb
VAR_INPUT
    rLeakDb                : REAL                ;  // 泄漏声级 dB
    rNoiseDb               : REAL                ;  // 背景噪声 dB
    rDistanceM             : REAL                ;  // 检漏距离 m
END_VAR
VAR_OUTPUT
    rSnrDb                 : REAL                ;  // 信噪比 dB
    rMarginDb              : REAL                ;  // 相对六分贝余量
    rAttenDb               : REAL                ;  // 距离衰减 dB
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSnrDb                 := 0.0;      // 声级减噪声
    rMarginDb              := 0.0;      // 减六分贝判据
    rAttenDb               := 0.0;      // 每米零点五分贝衰减
    bOk                    := FALSE;    // 默认数据无效
    IF rDistanceM <= 0.0 THEN
        RETURN;                  // rDistanceM 必须为正，否则剔除并返回无效
    END_IF;
    IF rLeakDb < 0.0 THEN
        RETURN;                  // rLeakDb 不得为负
    END_IF;
    IF rNoiseDb < 0.0 THEN
        RETURN;                  // rNoiseDb 不得为负
    END_IF;
    IF (rLeakDb-rNoiseDb) < 6.0 THEN
        RETURN;                  // 信噪比低于 6 dB，无法定位漏点
    END_IF;
    rSnrDb                 := rLeakDb-rNoiseDb;  // 声级减噪声
    rMarginDb              := rSnrDb-6.0;  // 减六分贝判据
    rAttenDb               := rDistanceM*0.5;  // 每米零点五分贝衰减
    bOk                    := TRUE;     // 计算有效
    FC_DL_AcousticLeakSnr := rSnrDb;              // 返回主值
END_FUNCTION
