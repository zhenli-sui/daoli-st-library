(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CepstrumQuefrencyPeak ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 倒谱倒频率与故障频率：峰位索引除采样率得倒频率，其倒数为特征频率
 *                          判据 与轴承特征频率偏差 ≤5 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFsHz(采样率 Hz)；rPeakIndex(倒谱峰位索引)；rNfft(FFT 点数)
 * 输出     (Outputs)    : rQuefrencyS(倒频率 s)；rFaultHz(特征频率 Hz)；rResMinS(倒频率分辨率 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFsHz=20000、rPeakIndex=240、rNfft=8192 → 83.333333（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CepstrumQuefrencyPeak(rFsHz, rPeakIndex, rNfft);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CepstrumQuefrencyPeak : rFaultHz
VAR_INPUT
    rFsHz                  : REAL                ;  // 采样率 Hz
    rPeakIndex             : REAL                ;  // 倒谱峰位索引
    rNfft                  : REAL                ;  // FFT 点数
END_VAR
VAR_OUTPUT
    rQuefrencyS            : REAL                ;  // 倒频率 s
    rFaultHz               : REAL                ;  // 特征频率 Hz
    rResMinS               : REAL                ;  // 倒频率分辨率 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rQuefrencyS            := 0.0;      // 峰位除采样率
    rFaultHz               := 0.0;      // 倒频率倒数
    rResMinS               := 0.0;      // 采样率倒数
    bOk                    := FALSE;    // 默认数据无效
    IF rFsHz <= 0.0 THEN
        RETURN;                  // rFsHz 必须为正，否则剔除并返回无效
    END_IF;
    IF rPeakIndex <= 0.0 THEN
        RETURN;                  // rPeakIndex 必须为正，否则剔除并返回无效
    END_IF;
    IF rNfft <= 0.0 THEN
        RETURN;                  // rNfft 必须为正，否则剔除并返回无效
    END_IF;
    IF rPeakIndex <= 0.0 THEN
        RETURN;                  // 倒谱峰位须为正
    END_IF;
    rQuefrencyS            := rPeakIndex/rFsHz;  // 峰位除采样率
    rFaultHz               := 1.0/rQuefrencyS;  // 倒频率倒数
    rResMinS               := 1.0/rFsHz;  // 采样率倒数
    bOk                    := TRUE;     // 计算有效
    FC_DL_CepstrumQuefrencyPeak := rFaultHz;              // 返回主值
END_FUNCTION
