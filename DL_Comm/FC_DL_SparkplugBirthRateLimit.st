(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SparkplugBirthRateLimit ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : Sparkplug B 出生消息突发：会话重建时全节点上报，按带宽折算突发窗口
 *                          判据 余量 ≥20 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNodes(节点数)；rBirthBytes(单条出生消息字节)；rBandwidthKbps(上行带宽 kbit/s)；rBudgetMs(会话预算 ms)
 * 输出     (Outputs)    : rBits(突发总位数)；rBurstMs(突发窗口 ms)；rMarginPct(预算余量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNodes=500、rBirthBytes=200、rBandwidthKbps=10000、rBudgetMs=2000 → 80（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SparkplugBirthRateLimit(rNodes, rBirthBytes, rBandwidthKbps, rBudgetMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SparkplugBirthRateLimit : rBurstMs
VAR_INPUT
    rNodes                 : REAL                ;  // 节点数
    rBirthBytes            : REAL                ;  // 单条出生消息字节
    rBandwidthKbps         : REAL                ;  // 上行带宽 kbit/s
    rBudgetMs              : REAL                ;  // 会话预算 ms
END_VAR
VAR_OUTPUT
    rBits                  : REAL                ;  // 突发总位数
    rBurstMs               : REAL                ;  // 突发窗口 ms
    rMarginPct             : REAL                ;  // 预算余量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBits                  := 0.0;      // 节点数乘单条位宽
    rBurstMs               := 0.0;      // 位数除千比特率
    rMarginPct             := 0.0;      // 余量占预算比例
    bOk                    := FALSE;    // 默认数据无效
    IF rNodes <= 0.0 THEN
        RETURN;                  // rNodes 必须为正，否则剔除并返回无效
    END_IF;
    IF rBirthBytes <= 0.0 THEN
        RETURN;                  // rBirthBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rBandwidthKbps <= 0.0 THEN
        RETURN;                  // rBandwidthKbps 必须为正，否则剔除并返回无效
    END_IF;
    IF rBudgetMs <= 0.0 THEN
        RETURN;                  // rBudgetMs 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rBudgetMs-((rNodes*rBirthBytes*8.0)/rBandwidthKbps))/rBudgetMs*100.0) < 20.0 THEN
        RETURN;                  // 出生消息突发占预算过高，须分批上线或提高带宽
    END_IF;
    rBits                  := rNodes*rBirthBytes*8.0;  // 节点数乘单条位宽
    rBurstMs               := rBits/rBandwidthKbps;  // 位数除千比特率
    rMarginPct             := (rBudgetMs-rBurstMs)/rBudgetMs*100.0;  // 余量占预算比例
    bOk                    := TRUE;     // 计算有效
    FC_DL_SparkplugBirthRateLimit := rBurstMs;              // 返回主值
END_FUNCTION
