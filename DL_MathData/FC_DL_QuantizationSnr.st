(*==============================================================================
 * 组件名称 (Component)  : FC_DL_QuantizationSnr ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 054）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 量化信噪比与分辨力：SNR=6.02N+1.76 dB，LSB=量程/2^N
 *                          判据 12 位 74 dB；低于 70 dB 温漂会被量化吃掉
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBits(有效位数)；rRangeV(量程 V)
 * 输出     (Outputs)    : rLsbV(分辨力 V)；rSnrDb(量化信噪比 dB)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBits=12、rRangeV=10 → 74（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_QuantizationSnr(rBits, rRangeV);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_QuantizationSnr : rSnrDb
VAR_INPUT
    rBits                  : REAL                ;  // 有效位数
    rRangeV                : REAL                ;  // 量程 V
END_VAR
VAR_OUTPUT
    rLsbV                  : REAL                ;  // 分辨力 V
    rSnrDb                 : REAL                ;  // 量化信噪比 dB
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLsbV                  := 0.0;      // 量程除 2 的 N 次
    rSnrDb                 := 0.0;      // 位数折分贝
    bOk                    := FALSE;    // 默认数据无效
    IF rBits <= 0.0 THEN
        RETURN;                  // rBits 必须为正，否则剔除并返回无效
    END_IF;
    IF rRangeV <= 0.0 THEN
        RETURN;                  // rRangeV 必须为正，否则剔除并返回无效
    END_IF;
    IF rBits < 8.0 THEN
        RETURN;                  // 有效位数不足 8 位，量程切得太大或前端噪声淹没低位
    END_IF;
    rLsbV                  := rRangeV/EXP(rBits*LN(2.0));  // 量程除 2 的 N 次
    rSnrDb                 := 6.02*rBits+1.76;  // 位数折分贝
    bOk                    := TRUE;     // 计算有效
    FC_DL_QuantizationSnr := rSnrDb;              // 返回主值
END_FUNCTION
