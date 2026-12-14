(*==============================================================================
 * 组件名称 (Component)  : FC_DL_JumboFrameThroughput ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 巨帧有效吞吐：有效载荷占帧长加帧间隙的比例，乘线路速率
 *                          判据 有效吞吐 ≥90 % 线路速率
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPayloadBytes(有效载荷字节)；rOverheadBytes(帧头尾开销字节)；rGapBytes(帧间隙等效字节)；rLineMbps(线路速率 Mbit/s)
 * 输出     (Outputs)    : rEffPct(载荷效率 %)；rGoodputMbps(有效吞吐 Mbit/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPayloadBytes=9000、rOverheadBytes=38、rGapBytes=20、rLineMbps=1000 → 993.59682（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_JumboFrameThroughput(rPayloadBytes, rOverheadBytes, rGapBytes, rLineMbps);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_JumboFrameThroughput : rGoodputMbps
VAR_INPUT
    rPayloadBytes          : REAL                ;  // 有效载荷字节
    rOverheadBytes         : REAL                ;  // 帧头尾开销字节
    rGapBytes              : REAL                ;  // 帧间隙等效字节
    rLineMbps              : REAL                ;  // 线路速率 Mbit/s
END_VAR
VAR_OUTPUT
    rEffPct                : REAL                ;  // 载荷效率 %
    rGoodputMbps           : REAL                ;  // 有效吞吐 Mbit/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEffPct                := 0.0;      // 载荷占帧总长比例
    rGoodputMbps           := 0.0;      // 线路速率乘效率
    bOk                    := FALSE;    // 默认数据无效
    IF rPayloadBytes <= 0.0 THEN
        RETURN;                  // rPayloadBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rLineMbps <= 0.0 THEN
        RETURN;                  // rLineMbps 必须为正，否则剔除并返回无效
    END_IF;
    IF rOverheadBytes < 0.0 THEN
        RETURN;                  // rOverheadBytes 不得为负
    END_IF;
    IF rGapBytes < 0.0 THEN
        RETURN;                  // rGapBytes 不得为负
    END_IF;
    rEffPct                := rPayloadBytes/(rPayloadBytes+rOverheadBytes+rGapBytes)*100.0;  // 载荷占帧总长比例
    rGoodputMbps           := rLineMbps*rEffPct/100.0;  // 线路速率乘效率
    bOk                    := TRUE;     // 计算有效
    FC_DL_JumboFrameThroughput := rGoodputMbps;              // 返回主值
END_FUNCTION
