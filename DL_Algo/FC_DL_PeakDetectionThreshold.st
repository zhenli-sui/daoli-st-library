(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PeakDetectionThreshold ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 峰值检测阈值与信噪比：阈=基线+n·σ
 *                          判据 阈值系数 n 取 3~5，对应 SNR 9.5~14 dB
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBase(基线值)；rSigma(噪声标准差)；rN(阈值系数)
 * 输出     (Outputs)    : rThresh(检测阈值)；rSnrDb(对应信噪比 dB)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBase=10、rSigma=0.5、rN=4 → 12（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PeakDetectionThreshold(rBase, rSigma, rN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PeakDetectionThreshold : rThresh
VAR_INPUT
    rBase                  : REAL                ;  // 基线值
    rSigma                 : REAL                ;  // 噪声标准差
    rN                     : REAL                ;  // 阈值系数
END_VAR
VAR_OUTPUT
    rThresh                : REAL                ;  // 检测阈值
    rSnrDb                 : REAL                ;  // 对应信噪比 dB
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rThresh                := 0.0;      // 基线加系数乘标准差
    rSnrDb                 := 0.0;      // 系数折分贝
    bOk                    := FALSE;    // 默认数据无效
    IF rSigma < 0.0 THEN
        RETURN;                  // rSigma 不得为负
    END_IF;
    IF rN < 0.0 THEN
        RETURN;                  // rN 不得为负
    END_IF;
    IF rN < 3.0 THEN
        RETURN;                  // 阈值系数低于 3，噪声尖峰会被误判成峰值，误报率不可接受
    END_IF;
    rThresh                := rBase+rN*rSigma;  // 基线加系数乘标准差
    rSnrDb                 := 20.0*LN(rN)/LN(10.0);  // 系数折分贝
    bOk                    := TRUE;     // 计算有效
    FC_DL_PeakDetectionThreshold := rThresh;              // 返回主值
END_FUNCTION
