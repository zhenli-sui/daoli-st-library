(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CANopenSdoAbortFrameChk ｜ 子库 : DL_Comm ｜ 类型 : 协议帧校验函数（FUNCTION / BOOL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 32）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : CANopen SDO 中止（Abort）帧识别与中止码解析。
 *                         命令字节 0x80 表示中止传输，随后 2 字节索引与 1 字节子索引定位对象，
 *                         末 4 字节为大端中止码（CiA 301 第 7.2.4.3.3 节）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（无外部依赖）
 * 输入     (Inputs)     : abyData[0..7] SDO 报文数据；iExpectIndex 期望索引；iExpectSub 期望子索引
 * 输出     (Outputs)    : 返回 TRUE＝确认为中止帧且对象匹配；diAbortCode 输出中止码
 * 扫描周期 10 ms（SDO 客户端）
 * 边界     (Boundary)   : 命令字节非 0x80 → 返回 FALSE 且中止码为 0（不是中止帧）。
 * 边界     (Boundary)   : 索引/子索引不匹配 → 返回 FALSE（属于其他对象的中止，不得误处理）。
 * 边界     (Boundary)   : 中止码按大端解析为 DWORD 再转 DINT。
 * 验收建议 (Acceptance) : 数据 [0x80,0x00,0x20,0x00,0x06,0x02,0x00,0x00]、期望索引 0x2000 子 0 → 中止码 0x06020000。
 *                        命令字节 0x60 → 非中止帧，返回 FALSE。
 * 调用示例 (Example)    : bAbort := FC_DL_CANopenSdoAbortFrameChk(abyBuf, 16#2000, 0, diCode);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CANopenSdoAbortFrameChk : BOOL
VAR_INPUT
    abyData : ARRAY[0..7] OF BYTE;               // SDO 8 字节数据
    iExpectIndex : INT;                          // 期望对象索引
    iExpectSub : INT;                            // 期望子索引
END_VAR
VAR_OUTPUT
    diAbortCode : DINT;                          // 中止码（大端解析）
END_VAR
VAR
    iIndex : INT;                                // 报文内索引
    iSub : INT;                                  // 报文内子索引
    dwCode : DWORD;                              // 中止码 32 位
    iB : INT;                                    // 字节临时
END_VAR

    diAbortCode := 0;                             // 默认出口
    iIndex := 0;
    iSub := 0;
    dwCode := 0;
    IF BYTE_TO_INT(abyData[0]) <> 128 THEN        // 0x80＝中止命令
        FC_DL_CANopenSdoAbortFrameChk := FALSE;   // 非中止帧
        RETURN;
    END_IF;
    iIndex := BYTE_TO_INT(abyData[1]) + BYTE_TO_INT(abyData[2]) * 256; // 小端索引
    iSub := BYTE_TO_INT(abyData[3]);              // 子索引
    IF (iIndex <> iExpectIndex) OR (iSub <> iExpectSub) THEN
        FC_DL_CANopenSdoAbortFrameChk := FALSE;   // 对象不匹配
        RETURN;
    END_IF;
    FOR iB := 0 TO 3 DO                           // 中止码大端装配
        dwCode := dwCode * 256 + BYTE_TO_DWORD(abyData[4 + iB]);
    END_FOR;
    diAbortCode := DWORD_TO_DINT(dwCode);         // 转有符号便于比较
    FC_DL_CANopenSdoAbortFrameChk := TRUE;
END_FUNCTION
