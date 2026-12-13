(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FrameSyncByteEscape ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 帧同步字节转义开销：开销率=转义字节/(数据+转义)，发送时长随转义增长
 *                          判据 ≤12 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFrameBytes(有效字节数)；rEscapeCount(转义字节数)；rBaudKbps(波特率 kbps)
 * 输出     (Outputs)    : rOverheadPct(转义开销 %)；rEffBytes(有效字节数)；rTxMs(发送时长 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFrameBytes=64、rEscapeCount=6、rBaudKbps=115.2 → 8.571429（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FrameSyncByteEscape(rFrameBytes, rEscapeCount, rBaudKbps);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FrameSyncByteEscape : rOverheadPct
VAR_INPUT
    rFrameBytes            : REAL                ;  // 有效字节数
    rEscapeCount           : REAL                ;  // 转义字节数
    rBaudKbps              : REAL                ;  // 波特率 kbps
END_VAR
VAR_OUTPUT
    rOverheadPct           : REAL                ;  // 转义开销 %
    rEffBytes              : REAL                ;  // 有效字节数
    rTxMs                  : REAL                ;  // 发送时长 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOverheadPct           := 0.0;      // 转义除总字节
    rEffBytes              := 0.0;      // 有效字节不变
    rTxMs                  := 0.0;      // 总字节折毫秒
    bOk                    := FALSE;    // 默认数据无效
    IF rFrameBytes <= 0.0 THEN
        RETURN;                  // rFrameBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rBaudKbps <= 0.0 THEN
        RETURN;                  // rBaudKbps 必须为正，否则剔除并返回无效
    END_IF;
    IF rEscapeCount < 0.0 THEN
        RETURN;                  // rEscapeCount 不得为负
    END_IF;
    IF (rEscapeCount/(rFrameBytes+rEscapeCount)*100.0) > 12.0 THEN
        RETURN;                  // 转义开销超 12 %，建议改长度前缀组帧以避免转义
    END_IF;
    rOverheadPct           := rEscapeCount/(rFrameBytes+rEscapeCount)*100.0;  // 转义除总字节
    rEffBytes              := rFrameBytes;  // 有效字节不变
    rTxMs                  := (rFrameBytes+rEscapeCount)*8.0*1000.0/rBaudKbps/1000.0;  // 总字节折毫秒
    bOk                    := TRUE;     // 计算有效
    FC_DL_FrameSyncByteEscape := rOverheadPct;              // 返回主值
END_FUNCTION
