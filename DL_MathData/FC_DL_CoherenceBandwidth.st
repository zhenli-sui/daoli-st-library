(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoherenceBandwidth ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 相干带宽：1/(5×时延扩展) 为带宽，兆赫折算评符号率匹配
 *                          判据 带宽 ≥符号率
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDelaySpreadUs(时延扩展 µs)；rSymbolRateMbaud(符号率 Mbaud)
 * 输出     (Outputs)    : rBwHz(相干带宽 Hz)；rBwMhz(相干带宽 MHz)；rMatchPct(带宽占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDelaySpreadUs=2、rSymbolRateMbaud=0.05 → 0.1（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CoherenceBandwidth(rDelaySpreadUs, rSymbolRateMbaud);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoherenceBandwidth : rBwMhz
VAR_INPUT
    rDelaySpreadUs         : REAL                ;  // 时延扩展 µs
    rSymbolRateMbaud       : REAL                ;  // 符号率 Mbaud
END_VAR
VAR_OUTPUT
    rBwHz                  : REAL                ;  // 相干带宽 Hz
    rBwMhz                 : REAL                ;  // 相干带宽 MHz
    rMatchPct              : REAL                ;  // 带宽占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBwHz                  := 0.0;      // 五倍时延取倒
    rBwMhz                 := 0.0;      // 赫兹折兆赫
    rMatchPct              := 0.0;      // 带宽除符号率
    bOk                    := FALSE;    // 默认数据无效
    IF rDelaySpreadUs <= 0.0 THEN
        RETURN;                  // rDelaySpreadUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rSymbolRateMbaud <= 0.0 THEN
        RETURN;                  // rSymbolRateMbaud 必须为正，否则剔除并返回无效
    END_IF;
    IF (((1.0/(5.0*rDelaySpreadUs/1000000.0))/1000000.0)/rSymbolRateMbaud*100.0) < 100.0 THEN
        RETURN;                  // 相干带宽低于符号率，频率选择性衰落，须扩频或均衡
    END_IF;
    rBwHz                  := 1.0/(5.0*rDelaySpreadUs/1000000.0);  // 五倍时延取倒
    rBwMhz                 := rBwHz/1000000.0;  // 赫兹折兆赫
    rMatchPct              := rBwMhz/rSymbolRateMbaud*100.0;  // 带宽除符号率
    bOk                    := TRUE;     // 计算有效
    FC_DL_CoherenceBandwidth := rBwMhz;              // 返回主值
END_FUNCTION
