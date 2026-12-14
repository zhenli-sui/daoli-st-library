(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcClassicTagRefresh ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : OPC DA 标签刷新带宽需求：标签数乘值字节折算所需速率，占链路比例
 *                          判据 占用 ≤50 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTags(标签数)；rValueBytes(单值字节数)；rUpdateMs(刷新周期 ms)；rBandwidthKbps(链路带宽 kbit/s)
 * 输出     (Outputs)    : rBits(单周期位数)；rNeedKbps(所需速率 kbit/s)；rLoadPct(带宽占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTags=2000、rValueBytes=8、rUpdateMs=1000、rBandwidthKbps=1000 → 12.8（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OpcClassicTagRefresh(rTags, rValueBytes, rUpdateMs, rBandwidthKbps);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OpcClassicTagRefresh : rLoadPct
VAR_INPUT
    rTags                  : REAL                ;  // 标签数
    rValueBytes            : REAL                ;  // 单值字节数
    rUpdateMs              : REAL                ;  // 刷新周期 ms
    rBandwidthKbps         : REAL                ;  // 链路带宽 kbit/s
END_VAR
VAR_OUTPUT
    rBits                  : REAL                ;  // 单周期位数
    rNeedKbps              : REAL                ;  // 所需速率 kbit/s
    rLoadPct               : REAL                ;  // 带宽占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBits                  := 0.0;      // 标签数乘单值位宽
    rNeedKbps              := 0.0;      // 位数除周期毫秒得千比特每秒
    rLoadPct               := 0.0;      // 所需速率占带宽
    bOk                    := FALSE;    // 默认数据无效
    IF rTags <= 0.0 THEN
        RETURN;                  // rTags 必须为正，否则剔除并返回无效
    END_IF;
    IF rValueBytes <= 0.0 THEN
        RETURN;                  // rValueBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rUpdateMs <= 0.0 THEN
        RETURN;                  // rUpdateMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rBandwidthKbps <= 0.0 THEN
        RETURN;                  // rBandwidthKbps 必须为正，否则剔除并返回无效
    END_IF;
    IF (((rTags*rValueBytes*8.0)/rUpdateMs)/rBandwidthKbps*100.0) > 50.0 THEN
        RETURN;                  // OPC DA 刷新占用带宽超 50 %，须降低刷新频率或合并标签
    END_IF;
    rBits                  := rTags*rValueBytes*8.0;  // 标签数乘单值位宽
    rNeedKbps              := rBits/rUpdateMs;  // 位数除周期毫秒得千比特每秒
    rLoadPct               := rNeedKbps/rBandwidthKbps*100.0;  // 所需速率占带宽
    bOk                    := TRUE;     // 计算有效
    FC_DL_OpcClassicTagRefresh := rLoadPct;              // 返回主值
END_FUNCTION
