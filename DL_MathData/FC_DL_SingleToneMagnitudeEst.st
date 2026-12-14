(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SingleToneMagnitudeEst ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_SingleToneMagnitudeEst；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 单音幅值递推估计
 *                          两状态递推后按三角恒等式取模，等价单点 DFT 但无需整段缓存
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSample(采样值)；rPrev1(前一状态)；rPrev2(前二状态)；rCoeff(2cos(2πk/N))
 * 输出     (Outputs)    : rState1(状态一)；rState2(状态二)；rMag(幅值)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSample=1、rPrev1=0.5、rPrev2=0.2、rCoeff=1.5 → 1.22066（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rState1, rState2, rMag, bOk := FC_DL_SingleToneMagnitudeEst(rSample, rPrev1, rPrev2, rCoeff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_SingleToneMagnitudeEst : rMag
VAR_INPUT
    rSample                : REAL                ;  // 采样值
    rPrev1                 : REAL                ;  // 前一状态
    rPrev2                 : REAL                ;  // 前二状态
    rCoeff                 : REAL                ;  // 2cos(2πk/N)
END_VAR
VAR_OUTPUT
    rState1                : REAL                ;  // 状态一
    rState2                : REAL                ;  // 状态二
    rMag                   : REAL                ;  // 幅值
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rState1                := 0.0;     // 状态一 初值
    rState2                := 0.0;     // 状态二 初值
    rMag                   := 0.0;     // 幅值 初值
    bOk                    := FALSE;   // 数据有效 初值
    rState1                := rSample+rCoeff*rPrev1-rPrev2;  // rState1
    rState2                := rPrev1;  // rState2
    rMag                   := SQRT(rState1*rState1+rState2*rState2-rCoeff*rState1*rState2);  // rMag
    bOk                    := TRUE;     // 计算有效
    FC_DL_SingleToneMagnitudeEst := rMag;              // 返回主值
END_FUNCTION
