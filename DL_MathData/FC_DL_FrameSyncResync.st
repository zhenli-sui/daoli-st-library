(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FrameSyncResync
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·帧同步
 * 功能 (Function)       :
 *   字节流滑移重同步：在缓冲中搜索帧头字节，返回首个可用帧的偏移与被丢弃字节数。
 *     在 [nFrom, nLen−nHeaderLen] 内找 aBuf[i] = nSyncByte 且后续位置也满足帧头特征的位置
 *   为什么要找“两字节确认”而不是单字节：单字节同步码（0x7E、0x02）在数据段里也会出现，
 *   单字节匹配会把载荷当中断帧，导致一帧被拆成两帧、校验反复失败。
 *   找不到时 bFound=FALSE 且 nOffset=−1，上层应保留末尾 nHeaderLen−1 字节再收新数据，
 *   否则跨缓冲边界的帧头会被丢掉。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据Modbus 应用协议规范 V1.1b3 第 4.2 节（寄存器与字节序）、IEEE 754-2019（浮点编码）、RFC 1071（互联网校验和计算）、ISO 11898-1 与 SAE J1939-71（CAN 信号编码与起始位约定）、Google Protocol Buffers 编码规范（varint 与 zigzag）、IEC 61131-3 第 2 版 6.5.2（位串与整型转换）、IEC 60751/60584（采样值打包惯例）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只定位，不校验整帧 CRC；缓冲长度越界时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] aBuf          : ARRAY[0..255] OF INT     ｜ 接收缓冲（0..255）
// [IN  ] nLen          : INT                      ｜ 有效长度（2..256）
// [IN  ] nSyncByte     : INT                      ｜ 帧头首字节（0..255）
// [IN  ] nSyncByte2    : INT                      ｜ 帧头第二字节（−1 表示不校验）
// [IN  ] nFrom         : INT                      ｜ 起始搜索位置（0..255）
// [OUT ] nOffset       : INT                      ｜ 帧头偏移（未找到为 −1）
// [OUT ] nSkipped      : INT                      ｜ 被丢弃的字节数
// [OUT ] bFound        : BOOL                     ｜ 找到可用帧头
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: 首个满足 buf[i]=sync 且 (sync2<0 或 buf[i+1]=sync2) 的 i
// 调用示例 / usage:
//   bOk := FC_DL_FrameSyncResync(aBuf := aRx, nLen := 40, nSyncByte := 16#7E,
//            nSyncByte2 := 16#A5, nFrom := 0, nOffset => nO, nSkipped => nS,
//            bFound => bF, bOk => bV);
//   // 前 9 字节为残帧 → nOffset=9，nSkipped=9；若只剩单字节 0x7E 则不匹配
// 扫描周期 / scan:  每次收包调用；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FrameSyncResync : BOOL
VAR_INPUT
    aBuf           : ARRAY[0..255] OF INT;
    nLen           : INT;
    nSyncByte      : INT;
    nSyncByte2     : INT;
    nFrom          : INT;
END_VAR
VAR_OUTPUT
    nOffset        : INT;
    nSkipped       : INT;
    bFound         : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    i              : INT;
    nLast          : INT;
END_VAR
bOk := FALSE; nOffset := -1; nSkipped := 0; bFound := FALSE;
IF (nLen < 2) OR (nLen > 256) OR (nFrom < 0) OR (nFrom > 255) THEN
    FC_DL_FrameSyncResync := FALSE;
    RETURN;
END_IF;
IF (nSyncByte < 0) OR (nSyncByte > 255) THEN
    FC_DL_FrameSyncResync := FALSE;
    RETURN;
END_IF;

// 段 1｜可用的最后起始位置（要给第二字节留位）
IF nSyncByte2 >= 0 THEN
    nLast := nLen - 2;
ELSE
    nLast := nLen - 1;
END_IF;

// 段 2｜顺序搜索
IF nLast >= nFrom THEN
    FOR i := nFrom TO nLast DO
        IF aBuf[i] = nSyncByte THEN
            IF nSyncByte2 < 0 THEN
                nOffset := i;
                EXIT;
            ELSIF aBuf[i + 1] = nSyncByte2 THEN
                nOffset := i;
                EXIT;
            END_IF;
        END_IF;
    END_FOR;
END_IF;

bFound := nOffset >= 0;
IF bFound THEN
    nSkipped := nOffset - nFrom;
END_IF;
bOk := TRUE;
FC_DL_FrameSyncResync := bOk;
END_FUNCTION
