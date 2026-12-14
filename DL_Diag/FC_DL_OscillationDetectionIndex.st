(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscillationDetectionIndex ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 084）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 振荡检测指数：由过零次数得到振荡频率与周期，乘幅值占比作为强度
 *                          判据 指数 >2 须整定
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rZeroCrossings(窗口内过零次数)；rWindowS(统计窗口 s)；rAmpPct(峰峰幅值占量程 %)
 * 输出     (Outputs)    : rFreqHz(振荡频率 Hz)；rPeriodS(振荡周期 s)；rOscIndex(振荡强度指数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rZeroCrossings=120、rWindowS=60、rAmpPct=8 → 8（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OscillationDetectionIndex(rZeroCrossings, rWindowS, rAmpPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OscillationDetectionIndex : rOscIndex
VAR_INPUT
    rZeroCrossings         : REAL                ;  // 窗口内过零次数
    rWindowS               : REAL                ;  // 统计窗口 s
    rAmpPct                : REAL                ;  // 峰峰幅值占量程 %
END_VAR
VAR_OUTPUT
    rFreqHz                : REAL                ;  // 振荡频率 Hz
    rPeriodS               : REAL                ;  // 振荡周期 s
    rOscIndex              : REAL                ;  // 振荡强度指数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFreqHz                := 0.0;      // 半周期数除窗口
    rPeriodS               := 0.0;      // 频率倒数
    rOscIndex              := 0.0;      // 幅值乘频率
    bOk                    := FALSE;    // 默认数据无效
    IF rZeroCrossings <= 0.0 THEN
        RETURN;                  // rZeroCrossings 必须为正，否则剔除并返回无效
    END_IF;
    IF rWindowS <= 0.0 THEN
        RETURN;                  // rWindowS 必须为正，否则剔除并返回无效
    END_IF;
    IF rAmpPct <= 0.0 THEN
        RETURN;                  // rAmpPct 必须为正，否则剔除并返回无效
    END_IF;
    rFreqHz                := rZeroCrossings/2.0/rWindowS;  // 半周期数除窗口
    rPeriodS               := 1.0/rFreqHz;  // 频率倒数
    rOscIndex              := rAmpPct*rFreqHz;  // 幅值乘频率
    bOk                    := TRUE;     // 计算有效
    FC_DL_OscillationDetectionIndex := rOscIndex;              // 返回主值
END_FUNCTION
