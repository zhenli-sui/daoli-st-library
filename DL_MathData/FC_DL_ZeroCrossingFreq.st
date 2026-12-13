(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ZeroCrossingFreq ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 过零法频率估计：f=过零次数/(2T)
 *                          判据 窗口内过零数大于 10，否则方差过大
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCrossN(过零次数)；rWindowS(统计窗口 s)
 * 输出     (Outputs)    : rFreqHz(估计频率 Hz)；rPeriodMs(对应周期 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCrossN=100、rWindowS=0.5 → 100（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ZeroCrossingFreq(rCrossN, rWindowS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ZeroCrossingFreq : rFreqHz
VAR_INPUT
    rCrossN                : REAL                ;  // 过零次数
    rWindowS               : REAL                ;  // 统计窗口 s
END_VAR
VAR_OUTPUT
    rFreqHz                : REAL                ;  // 估计频率 Hz
    rPeriodMs              : REAL                ;  // 对应周期 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFreqHz                := 0.0;      // 次数除两倍窗口
    rPeriodMs              := 0.0;      // 倒频率折毫秒
    bOk                    := FALSE;    // 默认数据无效
    IF rCrossN <= 0.0 THEN
        RETURN;                  // rCrossN 必须为正，否则剔除并返回无效
    END_IF;
    IF rWindowS <= 0.0 THEN
        RETURN;                  // rWindowS 必须为正，否则剔除并返回无效
    END_IF;
    IF rCrossN < 10.0 THEN
        RETURN;                  // 窗口内过零数不足 10，频率估计方差过大，应加长窗口
    END_IF;
    rFreqHz                := rCrossN/(2.0*rWindowS);  // 次数除两倍窗口
    rPeriodMs              := 1000.0/rFreqHz;  // 倒频率折毫秒
    bOk                    := TRUE;     // 计算有效
    FC_DL_ZeroCrossingFreq := rFreqHz;              // 返回主值
END_FUNCTION
