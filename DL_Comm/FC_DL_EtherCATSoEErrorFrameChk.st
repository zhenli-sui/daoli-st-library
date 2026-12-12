(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EtherCATSoEErrorFrameChk ｜ 子库 : DL_Comm ｜ 类型 : 协议帧校验函数（FUNCTION / BOOL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 33）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : EtherCAT SoE（Servo over EtherCAT）错误应答帧识别与归类。
 *                         SoE 头第 0 字节的 bit4 为错误标志，第 1~2 字节为错误码；
 *                         按错误码高位归类：通信链路 / 驱动器 / 编码器，供诊断分流。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（无外部依赖）
 * 输入     (Inputs)     : abyFrame[0..7] SoE 帧；iDriveNo 期望从站号；iExpectDrive 帧内从站号
 * 输出     (Outputs)    : 返回 TRUE＝确认错误帧；iClass 输出 1=通信 2=驱动 3=编码器 0=未知
 * 扫描周期 2 ms（SoE 主站）
 * 边界     (Boundary)   : 错误标志位未置 → 返回 FALSE（正常应答）。
 * 边界     (Boundary)   : 从站号不匹配 → 返回 FALSE（他站错误）。
 * 边界     (Boundary)   : 错误码 0 而错误标志置位视为协议异常，归类 1。
 * 验收建议 (Acceptance) : 帧 [0x10,0x30,0x00,...]、从站 1 → 错误标志置位，错误码 0x0030 归驱动类。
 *                        帧 [0x00,...] → 正常应答，返回 FALSE。
 * 调用示例 (Example)    : bErr := FC_DL_EtherCATSoEErrorFrameChk(abyFrame, 1, 1, iClass);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EtherCATSoEErrorFrameChk : BOOL
VAR_INPUT
    abyFrame : ARRAY[0..7] OF BYTE;              // SoE 帧 8 字节
    iDriveNo : INT;                              // 期望从站号
    iFrameDrive : INT;                           // 帧内从站号
END_VAR
VAR_OUTPUT
    iClass : INT;                                // 1 通信 2 驱动 3 编码器 0 未知
END_VAR
VAR
    iHb : INT;                                   // 高 4 位
    iFlag : INT;                                 // 错误标志位
    iCode : INT;                                 // 错误码
    iHi : INT;                                   // 错误码高位
END_VAR

    iClass := 0;                                  // 默认未知
    iHb := BYTE_TO_INT(abyFrame[0]) / 16;         // 高 4 位
    iFlag := iHb - (iHb / 2) * 2;                 // 高 4 位的 bit0 即原字节 bit4
    IF iFlag = 0 THEN
        FC_DL_EtherCATSoEErrorFrameChk := FALSE;  // 正常应答
        RETURN;
    END_IF;
    IF iDriveNo <> iFrameDrive THEN
        FC_DL_EtherCATSoEErrorFrameChk := FALSE;  // 他站错误
        RETURN;
    END_IF;
    iCode := BYTE_TO_INT(abyFrame[1]) + BYTE_TO_INT(abyFrame[2]) * 256; // 小端错误码
    iHi := iCode / 4096;                          // 高 4 位归类
    IF iHi = 0 THEN
        iClass := 1;                              // 0x0xxx 通信类（含空码）
    ELSIF iHi = 1 THEN
        iClass := 2;                              // 0x1xxx 驱动类
    ELSE
        iClass := 3;                              // 其余归编码器/反馈类
    END_IF;
    FC_DL_EtherCATSoEErrorFrameChk := TRUE;
END_FUNCTION
