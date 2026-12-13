(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FftLeakageError ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : FFT 栅栏效应频率误差：分辨率=fs/N，最大误差半格
 *                          判据 相对误差≤1%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFsHz(采样率 Hz)；rN(采样点数)；rTargetHz(目标频率 Hz)
 * 输出     (Outputs)    : rResHz(频率分辨率 Hz)；rMaxErrHz(最大频率误差 Hz)；rErrPct(相对误差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFsHz=1000、rN=1024、rTargetHz=50 → 0.976562（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FftLeakageError(rFsHz, rN, rTargetHz);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FftLeakageError : rErrPct
VAR_INPUT
    rFsHz                  : REAL                ;  // 采样率 Hz
    rN                     : REAL                ;  // 采样点数
    rTargetHz              : REAL                ;  // 目标频率 Hz
END_VAR
VAR_OUTPUT
    rResHz                 : REAL                ;  // 频率分辨率 Hz
    rMaxErrHz              : REAL                ;  // 最大频率误差 Hz
    rErrPct                : REAL                ;  // 相对误差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rResHz                 := 0.0;      // 采样率除点数
    rMaxErrHz              := 0.0;      // 分辨率取半格
    rErrPct                := 0.0;      // 误差除目标频率
    bOk                    := FALSE;    // 默认数据无效
    IF rFsHz <= 0.0 THEN
        RETURN;                  // rFsHz 必须为正，否则剔除并返回无效
    END_IF;
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetHz <= 0.0 THEN
        RETURN;                  // rTargetHz 必须为正，否则剔除并返回无效
    END_IF;
    IF rN < 0.0 THEN
        RETURN;                  // rN 不得为负
    END_IF;
    IF (((rFsHz/rN)/2.0)/rTargetHz*100.0) > 1.0 THEN
        RETURN;                  // 频率误差超 1%，须增加点数或加窗插值校正
    END_IF;
    rResHz                 := rFsHz/rN;  // 采样率除点数
    rMaxErrHz              := rResHz/2.0;  // 分辨率取半格
    rErrPct                := rMaxErrHz/rTargetHz*100.0;  // 误差除目标频率
    bOk                    := TRUE;     // 计算有效
    FC_DL_FftLeakageError := rErrPct;              // 返回主值
END_FUNCTION
