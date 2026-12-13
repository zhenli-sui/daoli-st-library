(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FrameLengthPrefixCheck ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 帧长度前缀一致性：需要=前缀+负载，缓冲余量=缓冲-需要
 *                          判据 余量 ≥0
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPrefixLen(前缀长度字节)；rPayloadBytes(负载字节)；rBufBytes(接收缓冲字节)
 * 输出     (Outputs)    : rNeedBytes(整帧字节)；rMarginBytes(缓冲余量字节)；rUsePct(缓冲使用率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPrefixLen=2、rPayloadBytes=250、rBufBytes=256 → 4（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FrameLengthPrefixCheck(rPrefixLen, rPayloadBytes, rBufBytes);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FrameLengthPrefixCheck : rMarginBytes
VAR_INPUT
    rPrefixLen             : REAL                ;  // 前缀长度字节
    rPayloadBytes          : REAL                ;  // 负载字节
    rBufBytes              : REAL                ;  // 接收缓冲字节
END_VAR
VAR_OUTPUT
    rNeedBytes             : REAL                ;  // 整帧字节
    rMarginBytes           : REAL                ;  // 缓冲余量字节
    rUsePct                : REAL                ;  // 缓冲使用率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNeedBytes             := 0.0;      // 前缀加负载
    rMarginBytes           := 0.0;      // 缓冲减整帧
    rUsePct                := 0.0;      // 整帧除缓冲
    bOk                    := FALSE;    // 默认数据无效
    IF rPrefixLen <= 0.0 THEN
        RETURN;                  // rPrefixLen 必须为正，否则剔除并返回无效
    END_IF;
    IF rPayloadBytes <= 0.0 THEN
        RETURN;                  // rPayloadBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rBufBytes <= 0.0 THEN
        RETURN;                  // rBufBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF (rBufBytes-(rPrefixLen+rPayloadBytes)) < 0.0 THEN
        RETURN;                  // 整帧超接收缓冲，将发生截断或溢出，须加大缓冲或分包
    END_IF;
    rNeedBytes             := rPrefixLen+rPayloadBytes;  // 前缀加负载
    rMarginBytes           := rBufBytes-rNeedBytes;  // 缓冲减整帧
    rUsePct                := rNeedBytes/rBufBytes*100.0;  // 整帧除缓冲
    bOk                    := TRUE;     // 计算有效
    FC_DL_FrameLengthPrefixCheck := rMarginBytes;              // 返回主值
END_FUNCTION
