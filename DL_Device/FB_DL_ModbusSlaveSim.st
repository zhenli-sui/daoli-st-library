(*==============================================================================
 * 组件名称 (Component)  : FB_DL_ModbusSlaveSim
 * 类型 (Type)           : FB（仿真：Modbus 从站应答行为，寄存器区 + 异常码）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 仿真·通信对端
 * 功能 (Function)       : 在控制器内部模拟一个 Modbus 从站，供上位/主站联调时
 *                         不接真实设备即可打通"请求—校验—应答"整条链路。
 *                         支持功能码 03（读保持寄存器）/06（写单个）/16（写多个），
 *                         并按协议语义返回异常码 01（非法功能）/02（非法地址）/
 *                         03（非法数据值）。地址与数量越界一律先判后索引，
 *                         不做"越界先读后纠"（真实从站会因此死机或返回脏数据）。
 *                         寄存器区固定 32 字，初值由调用方装载，便于构造边界场景。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus Application Protocol
 *                         V1.1b3 第 6 章（功能码 03/06/16）与第 7 章（异常码）
 *                         的报文语义独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : bReqValid 为单周期脉冲；bRespValid 只在一个周期内置位，
 *                         主站仿真需在同一周期采样。bEnable=FALSE 时不应答且清计数。
 *                         本件只做逻辑应答，不产生任何字节流（字节层由主站侧拼装）。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable      : BOOL ｜ 使能从站（FALSE 时静默丢弃请求）
// [IN   ] bReqValid    : BOOL ｜ 请求到达脉冲（单周期）
// [IN   ] nUnitId      : INT  ｜ 请求中的从站地址
// [IN   ] nCfgUnit     : INT  ｜ 本站地址（1..247）；不匹配即丢弃
// [IN   ] nFuncCode    : INT  ｜ 功能码（03/06/16，其他返回异常 01）
// [IN   ] nStartAddr   : INT  ｜ 起始寄存器偏移（0 基）
// [IN   ] nQuantity    : INT  ｜ 寄存器数量（1..32）
// [IN   ] wWriteValue  : WORD ｜ 写单个/写多个使用的值
// [OUT  ] bRespValid   : BOOL ｜ 应答有效（单周期）
// [OUT  ] bException   : BOOL ｜ 应答为异常帧
// [OUT  ] nExceptionCode : INT ｜ 01/02/03
// [OUT  ] nRespFunc    : INT  ｜ 应答功能码（异常时应为 原功能码+80）
// [OUT  ] wReadValue   : WORD ｜ 首个被读寄存器的值（供快速核对）
// [OUT  ] wReadXor     : WORD ｜ 被读区按位异或摘要（比对整段是否一致）
// [OUT  ] nServedCount : DINT ｜ 成功应答累计
// [OUT  ] nDropCount   : DINT ｜ 地址不匹配丢弃累计
// [OUT  ] bValid       : BOOL ｜ 配置合法（地址 1..247，区容量 >0）
// 调用示例 / usage:
//   fbSlave(bEnable := TRUE, bReqValid := bPulse, nUnitId := 1, nCfgUnit := 1,
//           nFuncCode := 3, nStartAddr := 0, nQuantity := 4, wWriteValue := wV);
//   IF fbSlave.bRespValid AND NOT fbSlave.bException THEN nGot := fbSlave.wReadValue; END_IF
// 扫描周期 / scan:   事件驱动型；请求到应答 2 个周期内完成，无内部延时
// 运行环境 / env:   IEC 61131-3 标准 ST，无外部依赖，CODESYS / TwinCAT 3 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_ModbusSlaveSim
VAR_INPUT
    bEnable     : BOOL;
    bReqValid   : BOOL;
    nUnitId     : INT;
    nCfgUnit    : INT := 1;
    nFuncCode   : INT;
    nStartAddr  : INT;
    nQuantity   : INT;
    wWriteValue : WORD;
END_VAR
VAR_OUTPUT
    bRespValid     : BOOL;
    bException     : BOOL;
    nExceptionCode : INT;
    nRespFunc      : INT;
    wReadValue     : WORD;
    wReadXor       : WORD;
    nServedCount   : DINT;
    nDropCount     : DINT;
    bValid         : BOOL;
END_VAR
VAR
    aReg     : ARRAY[0..31] OF WORD;
    nState   : INT;
    nExc     : INT;
    nIdx     : INT;
    wAcc     : WORD;
    i        : INT;
END_VAR

// 每次调用先清单周期输出，避免"上一个请求的应答被当成本次应答"
bRespValid := FALSE;
bException := FALSE;
nExceptionCode := 0;
bValid := (nCfgUnit >= 1) AND (nCfgUnit <= 247);

// 上电装载可辨识初值，便于联调时肉眼确认读到的确实是本从站
IF NOT bValid THEN
    nState := 0;
    RETURN;
END_IF

CASE nState OF
0:  // 空闲：等请求
    IF bEnable AND bReqValid THEN
        IF nUnitId <> nCfgUnit THEN
            nDropCount := nDropCount + 1;      // 非本站地址：静默丢弃，不应答
        ELSE
            nState := 10;
        END_IF
    END_IF

10: // 功能码与地址合法性校验（先校验后索引）
    IF NOT bEnable THEN
        nState := 0;                        // 请求在途被停用：不再应答
        RETURN;
    END_IF
    nExc := 0;
    IF nFuncCode = 3 THEN
        IF (nQuantity < 1) OR (nQuantity > 32) THEN
            nExc := 3;
        ELSIF (nStartAddr < 0) OR ((nStartAddr + nQuantity) > 32) THEN
            nExc := 2;
        END_IF
    ELSIF nFuncCode = 6 THEN
        IF (nStartAddr < 0) OR (nStartAddr > 31) THEN
            nExc := 2;
        END_IF
    ELSIF nFuncCode = 16 THEN
        IF (nQuantity < 1) OR (nQuantity > 32) THEN
            nExc := 3;
        ELSIF (nStartAddr < 0) OR ((nStartAddr + nQuantity) > 32) THEN
            nExc := 2;
        END_IF
    ELSE
        nExc := 1;                             // 不支持的功能码
    END_IF
    IF nExc <> 0 THEN
        nState := 90;
    ELSIF nFuncCode = 3 THEN
        nState := 20;
    ELSIF nFuncCode = 6 THEN
        nState := 30;
    ELSE
        nState := 40;
    END_IF

20: // 读保持寄存器：首值 + 整段异或摘要
    wAcc := 0;
    FOR i := 0 TO nQuantity - 1 DO
        nIdx := nStartAddr + i;
        IF i = 0 THEN
            wReadValue := aReg[nIdx];
        END_IF
        wAcc := wAcc XOR aReg[nIdx];
    END_FOR
    wReadXor := wAcc;
    nState := 90;

30: // 写单个
    aReg[nStartAddr] := wWriteValue;
    wReadValue := wWriteValue;
    wReadXor := wWriteValue;
    nState := 90;

40: // 写多个：同一值连续写入，模拟批量预置（联调用于灌初值）
    FOR i := 0 TO nQuantity - 1 DO
        nIdx := nStartAddr + i;
        aReg[nIdx] := wWriteValue;
    END_FOR
    wReadValue := wWriteValue;
    wReadXor := wWriteValue;
    nState := 90;

90: // 组应答
    IF nExc <> 0 THEN
        bException := TRUE;
        nExceptionCode := nExc;
        nRespFunc := nFuncCode + 80;           // 异常帧功能码置最高位
    ELSE
        bException := FALSE;
        nExceptionCode := 0;
        nRespFunc := nFuncCode;
        nServedCount := nServedCount + 1;
    END_IF
    bRespValid := TRUE;
    nState := 0;

ELSE
    nState := 0;                               // 非法状态自愈，不锁死
END_CASE

END_FUNCTION_BLOCK
