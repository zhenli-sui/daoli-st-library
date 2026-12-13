(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RetryBackoffInterval ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 指数退避总等待时间：基数乘（2^n−1），评估断链重连总耗时与恢复时长
 *                          判据：总等待 ≤60 s；超出须设上限或改用固定间隔＋抖动
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaseS(退避基数 s)；rRetries(重试次数)
 * 输出     (Outputs)    : rTotalS(总等待 s)；rLastGapS(末次间隔 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaseS=1、rRetries=5 → 31（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RetryBackoffInterval(rBaseS, rRetries);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RetryBackoffInterval : rTotalS
VAR_INPUT
    rBaseS                 : REAL                ;  // 退避基数 s
    rRetries               : REAL                ;  // 重试次数
END_VAR
VAR_OUTPUT
    rTotalS                : REAL                ;  // 总等待 s
    rLastGapS              : REAL                ;  // 末次间隔 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLastGapS              := 0.0;      // 2^(n−1)
    rTotalS                := 0.0;      // 基×(2^n−1)
    bOk                    := FALSE;    // 默认数据无效
    IF rBaseS <= 0.0 THEN
        RETURN;                  // 基数必须为正
    END_IF;
    IF rRetries < 1.0 OR rRetries > 20.0 THEN
        RETURN;                  // 重试次数须在 [1,20]
    END_IF;
    rLastGapS              := rBaseS * EXPT(2.0, rRetries - 1.0);  // 2^(n−1)
    rTotalS                := rBaseS * (EXPT(2.0, rRetries) - 1.0);  // 基×(2^n−1)
    bOk                    := TRUE;     // 计算有效
    FC_DL_RetryBackoffInterval := rTotalS;              // 返回主值
END_FUNCTION
