(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MbusFrameVarDecode
 * 类型 (Type)           : FC（通信：M-Bus 可变数据帧结构解析，EN 13757-3）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信协议·仪表总线
 * 功能 (Function)       : M-Bus 从站应答为可变长度帧：68H L L 68H C A CI ... CS 16H，
 *                         其中 L 为"其后字节数-3"，校验和 CS 为 C..数据末尾的模256和。
 *                         本函数做长度自洽、双起始符、校验和三重核对，输出控制码、
 *                         从站地址、CI 字段与数据区偏移，供上层按 DIF/VIF 继续解。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 EN 13757-3 帧格式与校验规则
 *                         独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 帧不合法时 bValid=FALSE 且 nDataOff=0，调用方不得继续解析。
 * 轮次 (Round)          : AUTHOR-R158 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// 参数说明 / Parameter reference
// [IN ] arBuf   : ARRAY[0..259] OF BYTE ｜ 接收缓冲
// [IN ] nLen    : INT  ｜ 缓冲有效长度
// [OUT] bValid  : BOOL ｜ 帧结构合法
// [OUT] nCtrl   : INT  ｜ 控制码 C 字段
// [OUT] nAddr   : INT  ｜ 从站地址 A 字段
// [OUT] nCi     : INT  ｜ CI 字段
// [OUT] nDataOff: INT  ｜ 数据区起始偏移
// [OUT] nDataLen: INT  ｜ 数据区长度
// 调用示例 / usage: bOk := FC_DL_MbusFrameVarDecode(arRx, nRx, bValid, nC, nA, nCi, nOff, nDL);
// 扫描周期 / scan:   收到完整帧后调用一次
// 运行环境 / env:   IEC 61131-3 标准 ST；BYTE 运算跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_MbusFrameVarDecode : BOOL
VAR_INPUT
    arBuf : ARRAY[0..259] OF BYTE;
    nLen  : INT;
END_VAR
VAR_OUTPUT
    bValid   : BOOL;
    nCtrl    : INT;
    nAddr    : INT;
    nCi      : INT;
    nDataOff : INT;
    nDataLen : INT;
END_VAR
VAR
    i      : INT;
    nL     : INT;
    nSum   : INT;
    nCsPos : INT;
END_VAR

bValid := FALSE;
nCtrl := 0;
nAddr := 0;
nCi := 0;
nDataOff := 0;
nDataLen := 0;

IF nLen < 9 THEN
    FC_DL_MbusFrameVarDecode := FALSE;
    RETURN;
END_IF

// 双起始符 68H 与长度字段自洽
IF (arBuf[0] <> 16#68) OR (arBuf[3] <> 16#68) THEN
    FC_DL_MbusFrameVarDecode := FALSE;
    RETURN;
END_IF

nL := BYTE_TO_INT(arBuf[1]);
IF (BYTE_TO_INT(arBuf[2]) <> nL) OR (nL < 3) THEN
    FC_DL_MbusFrameVarDecode := FALSE;
    RETURN;
END_IF

// 总长 = L + 6（双起始2 + 长度2 + L + CS + 结束1）
IF nLen < (nL + 6) THEN
    FC_DL_MbusFrameVarDecode := FALSE;
    RETURN;
END_IF

IF arBuf[nL + 5] <> 16#16 THEN
    FC_DL_MbusFrameVarDecode := FALSE;
    RETURN;
END_IF

// 校验和：C 到数据末尾的模 256 和
nCsPos := nL + 4;
nSum := 0;
FOR i := 4 TO (nCsPos - 1) DO
    nSum := nSum + BYTE_TO_INT(arBuf[i]);
END_FOR
nSum := nSum MOD 256;

IF nSum <> BYTE_TO_INT(arBuf[nCsPos]) THEN
    FC_DL_MbusFrameVarDecode := FALSE;
    RETURN;
END_IF

nCtrl := BYTE_TO_INT(arBuf[4]);
nAddr := BYTE_TO_INT(arBuf[5]);
nCi := BYTE_TO_INT(arBuf[6]);
nDataOff := 7;
nDataLen := nCsPos - 7;
IF nDataLen < 0 THEN
    nDataLen := 0;
END_IF

bValid := TRUE;
FC_DL_MbusFrameVarDecode := TRUE;
END_FUNCTION
