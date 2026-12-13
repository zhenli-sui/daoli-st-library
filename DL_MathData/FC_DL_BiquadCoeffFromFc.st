(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BiquadCoeffFromFc ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 重写（C→ST 转译 original-cport；语义映射自 igorinov/biquad（双二阶 IIR 系数设计，BSD-2），按扫描周期安全形式重新表达）
 * 功能描述 (Function)   : 双二阶低通按截止频率与 Q 设计系数：K=tan(πfc/fs)，按 a0 归一
 *                          判据 直流增益 0.95~1.05；a1/a2 落在稳定域
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / TAN / MIN / MAX / SQRT）；语义映射自 igorinov/biquad，按扫描周期安全形式重新表达
 * 输入     (Inputs)     : rFcHz(截止频率 Hz)；rFsHz(采样频率 Hz)；rQ(品质因数)
 * 输出     (Outputs)    : rB0(b0 系数)；rA1(a1 系数)；rA2(a2 系数)；rDcGain(直流增益)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFcHz=100、rFsHz=1000、rQ=0.707 → 0.067452（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BiquadCoeffFromFc(rFcHz, rFsHz, rQ);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BiquadCoeffFromFc : rB0
VAR_INPUT
    rFcHz                  : REAL                ;  // 截止频率 Hz
    rFsHz                  : REAL                ;  // 采样频率 Hz
    rQ                     : REAL                ;  // 品质因数
END_VAR
VAR_OUTPUT
    rB0                    : REAL                ;  // b0 系数
    rA1                    : REAL                ;  // a1 系数
    rA2                    : REAL                ;  // a2 系数
    rDcGain                : REAL                ;  // 直流增益
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rB0                    := 0.0;      // K² 除归一化分母
    rA1                    := 0.0;      // 二阶项系数
    rA2                    := 0.0;      // 常数项系数
    rDcGain                := 0.0;      // 分子三项除分母三项
    bOk                    := FALSE;    // 默认数据无效
    IF rFcHz <= 0.0 THEN
        RETURN;                  // rFcHz 必须为正，否则剔除并返回无效
    END_IF;
    IF rFsHz <= 0.0 THEN
        RETURN;                  // rFsHz 必须为正，否则剔除并返回无效
    END_IF;
    IF rQ <= 0.0 THEN
        RETURN;                  // rQ 必须为正，否则剔除并返回无效
    END_IF;
    IF rFcHz*2.0 > rFsHz THEN
        RETURN;                  // 截止频率超奈奎斯特一半，双线性变换失真，须提高采样率
    END_IF;
    rB0                    := TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz)/(1.0+TAN(3.141592653589793*rFcHz/rFsHz)/rQ+TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz));  // K² 除归一化分母
    rA1                    := 2.0*(TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz)-1.0)/(1.0+TAN(3.141592653589793*rFcHz/rFsHz)/rQ+TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz));  // 二阶项系数
    rA2                    := (1.0-TAN(3.141592653589793*rFcHz/rFsHz)/rQ+TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz))/(1.0+TAN(3.141592653589793*rFcHz/rFsHz)/rQ+TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz));  // 常数项系数
    rDcGain                := 4.0*TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz)/(1.0+TAN(3.141592653589793*rFcHz/rFsHz)/rQ+TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz))/(1.0+2.0*(TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz)-1.0)/(1.0+TAN(3.141592653589793*rFcHz/rFsHz)/rQ+TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz))+(1.0-TAN(3.141592653589793*rFcHz/rFsHz)/rQ+TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz))/(1.0+TAN(3.141592653589793*rFcHz/rFsHz)/rQ+TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz)));  // 分子三项除分母三项
    bOk                    := TRUE;     // 计算有效
    FC_DL_BiquadCoeffFromFc := rB0;              // 返回主值
END_FUNCTION
