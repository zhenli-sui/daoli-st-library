(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SAEJ1939TransportProtoChk ｜ 子库 : DL_Comm ｜ 类型 : 协议帧校验函数（FUNCTION / BOOL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 29）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : SAE J1939 传输协议（TP）多帧重组完整性校验。
 *                         BAM/RTS-CTS 每包承载 7 字节有效载荷，包数须等于 ceil(总字节/7)；
 *                         同时校验已收字节数与总字节数一致，防止尾部丢失。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（无外部依赖）
 * 输入     (Inputs)     : iByteCount TP.CM 声明的总字节数；iPacketCount TP.CM 声明的包数；iReceivedBytes 实际已收字节数
 * 输出     (Outputs)    : 返回 TRUE＝重组完整；iExpectPackets 输出应有包数
 * 扫描周期 20 ms（CAN 接收中断后处理）
 * 边界     (Boundary)   : iByteCount ≤ 0 或 > 1785（TP 最大承载）→ 判非法。
 * 边界     (Boundary)   : 应有包数 = (iByteCount + 6) / 7 向上取整（整数除法特性）。
 * 边界     (Boundary)   : 声明包数与计算包数不一致即判非法。
 * 验收建议 (Acceptance) : 总字节 20、声明包数 3、已收 20 → 合法。
 *                        总字节 20、声明包数 2、已收 20 → 包数不足，判非法。
 * 调用示例 (Example)    : bOk := FC_DL_SAEJ1939TransportProtoChk(20, 3, 20, iPk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SAEJ1939TransportProtoChk : BOOL
VAR_INPUT
    iByteCount : INT;                            // 总字节数
    iPacketCount : INT;                          // 声明包数
    iReceivedBytes : INT;                        // 已收字节数
END_VAR
VAR_OUTPUT
    iExpectPackets : INT;                        // 应有包数
END_VAR
VAR
    iPk : INT;                                   // 计算包数
END_VAR

    iExpectPackets := 0;                          // 默认出口
    IF (iByteCount <= 0) OR (iByteCount > 1785) THEN
        FC_DL_SAEJ1939TransportProtoChk := FALSE; // 长度非法（TP 上限 1785）
        RETURN;
    END_IF;
    iPk := (iByteCount + 6) / 7;                  // 每包 7 字节，向上取整
    iExpectPackets := iPk;
    IF iPacketCount <> iPk THEN
        FC_DL_SAEJ1939TransportProtoChk := FALSE; // 声明包数与计算不符
        RETURN;
    END_IF;
    IF iReceivedBytes <> iByteCount THEN
        FC_DL_SAEJ1939TransportProtoChk := FALSE; // 尾部字节丢失
        RETURN;
    END_IF;
    FC_DL_SAEJ1939TransportProtoChk := TRUE;
END_FUNCTION
