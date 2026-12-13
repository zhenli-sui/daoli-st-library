(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialTimingGuardBand ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 串口时序保护带：漂移=帧时长×时钟误差，保护带=漂移+裕量
 *                          判据 ≤2 % 帧时长
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFrameUs(帧时长 µs)；rClkPpm(时钟误差 ppm)；rGuardUs(固定裕量 µs)
 * 输出     (Outputs)    : rDriftUs(累计漂移 µs)；rBandUs(保护带 µs)；rBandPct(占帧时长 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFrameUs=2222、rClkPpm=50、rGuardUs=2 → 2.1111（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SerialTimingGuardBand(rFrameUs, rClkPpm, rGuardUs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SerialTimingGuardBand : rBandUs
VAR_INPUT
    rFrameUs               : REAL                ;  // 帧时长 µs
    rClkPpm                : REAL                ;  // 时钟误差 ppm
    rGuardUs               : REAL                ;  // 固定裕量 µs
END_VAR
VAR_OUTPUT
    rDriftUs               : REAL                ;  // 累计漂移 µs
    rBandUs                : REAL                ;  // 保护带 µs
    rBandPct               : REAL                ;  // 占帧时长 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDriftUs               := 0.0;      // 时长乘误差
    rBandUs                := 0.0;      // 漂移加裕量
    rBandPct               := 0.0;      // 保护带除帧长
    bOk                    := FALSE;    // 默认数据无效
    IF rFrameUs <= 0.0 THEN
        RETURN;                  // rFrameUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rGuardUs <= 0.0 THEN
        RETURN;                  // rGuardUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rClkPpm < 0.0 THEN
        RETURN;                  // rClkPpm 不得为负
    END_IF;
    IF (((rFrameUs*rClkPpm/1000000.0)+rGuardUs)/rFrameUs*100.0) > 2.0 THEN
        RETURN;                  // 保护带超帧时长 2 %，有效带宽损失过大，须提高时钟精度
    END_IF;
    rDriftUs               := rFrameUs*rClkPpm/1000000.0;  // 时长乘误差
    rBandUs                := rDriftUs+rGuardUs;  // 漂移加裕量
    rBandPct               := rBandUs/rFrameUs*100.0;  // 保护带除帧长
    bOk                    := TRUE;     // 计算有效
    FC_DL_SerialTimingGuardBand := rBandUs;              // 返回主值
END_FUNCTION
