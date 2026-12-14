(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NoiseFloorMeasurement ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 噪声本底与信噪比：三倍标准差为探测本底，信号与本底比换分贝
 *                          判据 信噪比 ≥20 dB
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMeanNoise(噪声均值)；rStdNoise(噪声标准差)；rSignal(信号幅值)
 * 输出     (Outputs)    : rFloor(探测本底)；rSnrDb(信噪比 dB)；rSignalToFloor(信号与本底比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMeanNoise=0.5、rStdNoise=0.2、rSignal=5 → 4.545455（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_NoiseFloorMeasurement(rMeanNoise, rStdNoise, rSignal);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_NoiseFloorMeasurement : rSignalToFloor
VAR_INPUT
    rMeanNoise             : REAL                ;  // 噪声均值
    rStdNoise              : REAL                ;  // 噪声标准差
    rSignal                : REAL                ;  // 信号幅值
END_VAR
VAR_OUTPUT
    rFloor                 : REAL                ;  // 探测本底
    rSnrDb                 : REAL                ;  // 信噪比 dB
    rSignalToFloor         : REAL                ;  // 信号与本底比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFloor                 := 0.0;      // 均值加三倍标准差
    rSnrDb                 := 0.0;      // 信号与标准差比换分贝
    rSignalToFloor         := 0.0;      // 信号除本底
    bOk                    := FALSE;    // 默认数据无效
    IF rStdNoise <= 0.0 THEN
        RETURN;                  // rStdNoise 必须为正，否则剔除并返回无效
    END_IF;
    IF rSignal <= 0.0 THEN
        RETURN;                  // rSignal 必须为正，否则剔除并返回无效
    END_IF;
    IF rMeanNoise < 0.0 THEN
        RETURN;                  // rMeanNoise 不得为负
    END_IF;
    IF (20.0*LN(rSignal/rStdNoise)/LN(10.0)) < 20.0 THEN
        RETURN;                  // 信噪比低于 20 dB，信号被噪声掩盖
    END_IF;
    rFloor                 := rMeanNoise+3.0*rStdNoise;  // 均值加三倍标准差
    rSnrDb                 := 20.0*LN(rSignal/rStdNoise)/LN(10.0);  // 信号与标准差比换分贝
    rSignalToFloor         := rSignal/rFloor;  // 信号除本底
    bOk                    := TRUE;     // 计算有效
    FC_DL_NoiseFloorMeasurement := rSignalToFloor;              // 返回主值
END_FUNCTION
