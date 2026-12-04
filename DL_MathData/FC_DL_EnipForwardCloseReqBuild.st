(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipForwardCloseReqBuild
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·EtherNet/IP
 * 功能 (Function)       :
 *   组装 CIP 服务 0x4E（Forward_Close）请求，用于主动释放一条已建立的 Class 1/3
 *   连接。字段顺序（不可调换，调换即被对端静默丢弃）：
 *   [0x4E][优先级/滴答][超时滴答][连接序号 2B][厂商标识 2B][发起方序号 4B]
 *   [对齐补位 1B][连接路径字数 1B][保留 1B=0][连接路径]
 *   ① **连接序号必须回填 Forward_Open 应答里给出的那个值**，不是自己发起时用的
 *      序号；填错时对端回 0x00 成功但连接并未释放，表现为"连接泄漏"，几小时后
 *      连接池耗尽才报警，最难查；
 *   ② 厂商标识与发起方序号同样必须与 Open 时一致，否则对端按"非本连接发起方"处理，
 *      可能直接丢弃该 Close；
 *   ③ 保留字节写 0，不能留前值；连接路径长度以**字数**计，须偶数长。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA《CIP Vol 1》第 3-5.5.3 节
 *                         （Forward_Close 请求字段表与连接序号语义）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/DWORD
 * 接口约定 (Contract)   : abyBuf 容量 ≥64；连接路径 ≤32 字节且偶数长
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nPriority     : INT   ｜ 优先级 0..3
// [IN ] nTickTime     : INT   ｜ 滴答编码 0..15
// [IN ] nTimeoutTick  : INT   ｜ 超时滴答 0..255
// [IN ] nConnSerial   : INT   ｜ 连接序号（回填 Open 应答值）
// [IN ] nVendorId     : INT   ｜ 厂商标识（与 Open 一致）
// [IN ] dwOriginSerial: DWORD ｜ 发起方序号（与 Open 一致）
// [IN ] abyConnPath   : ARRAY[0..31] OF BYTE ｜ 连接路径（EPATH，偶数长）
// [IN ] nPathLen      : INT   ｜ 连接路径字节数（须偶数）
// [IN_OUT] abyBuf     : ARRAY[0..63] OF BYTE ｜ 输出报文
// [OUT] nLen          : INT   ｜ 报文总字节数
// [OUT] bBad          : BOOL  ｜ 入参非法
// [RET] 成功          : BOOL
// 计算口径 / formula: 1+1+1+2+2+4+1+1+1+path = 14+path，再整体偶数化
// 调用示例 / usage:
//   bOk := FC_DL_EnipForwardCloseReqBuild(nPriority := 0, nTickTime := 0, nTimeoutTick := 10,
//            nConnSerial := nOpenSerial, nVendorId := 16#0001, dwOriginSerial := dwMySerial,
//            abyConnPath := aPath, nPathLen := 8, abyBuf := aBuf, nLen => nL, bBad => bB);
// 扫描周期 / scan:  每次释放连接调用一次；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EnipForwardCloseReqBuild : BOOL
VAR_INPUT
    nPriority      : INT;
    nTickTime      : INT;
    nTimeoutTick   : INT;
    nConnSerial    : INT;
    nVendorId      : INT;
    dwOriginSerial : DWORD;
    abyConnPath    : ARRAY[0..31] OF BYTE;
    nPathLen       : INT;
END_VAR
VAR_IN_OUT
    abyBuf         : ARRAY[0..63] OF BYTE;
END_VAR
VAR_OUTPUT
    nLen           : INT;
    bBad           : BOOL;
END_VAR
VAR
    nPos           : INT;
    i              : INT;
    dwT            : DWORD;
END_VAR
VAR CONSTANT
    DL_SVC_FWD_CLOSE : BYTE := 16#4E;
    DL_PATH_MAX      : INT := 32;
    DL_PRIO_MAX      : INT := 3;
    DL_TICK_MAX      : INT := 15;
END_VAR

FC_DL_EnipForwardCloseReqBuild := FALSE;
nLen := 0; bBad := FALSE;
FOR i := 0 TO 63 DO
    abyBuf[i] := 0;
END_FOR;

// 段 1｜入参校验
IF (nPriority < 0) OR (nPriority > DL_PRIO_MAX) THEN
    bBad := TRUE; RETURN;
END_IF;
IF (nTickTime < 0) OR (nTickTime > DL_TICK_MAX) THEN
    bBad := TRUE; RETURN;
END_IF;
IF (nTimeoutTick < 0) OR (nTimeoutTick > 255) THEN
    bBad := TRUE; RETURN;
END_IF;
IF (nConnSerial < 0) OR (nConnSerial > 65535) THEN
    bBad := TRUE; RETURN;
END_IF;
IF (nVendorId < 0) OR (nVendorId > 65535) THEN
    bBad := TRUE; RETURN;
END_IF;
IF (nPathLen < 1) OR (nPathLen > DL_PATH_MAX) THEN
    bBad := TRUE; RETURN;
END_IF;
IF (nPathLen MOD 2) <> 0 THEN
    bBad := TRUE; RETURN;
END_IF;

// 段 2｜服务码 + 优先级/滴答 + 超时滴答
abyBuf[0] := DL_SVC_FWD_CLOSE;
abyBuf[1] := DWORD_TO_BYTE(DINT_TO_DWORD(nPriority * 16 + nTickTime));
abyBuf[2] := DWORD_TO_BYTE(DINT_TO_DWORD(nTimeoutTick));
nPos := 3;

// 段 3｜连接序号（2B LE）——必须回填 Open 应答值
dwT := DINT_TO_DWORD(nConnSerial);
abyBuf[nPos] := DWORD_TO_BYTE(dwT);
abyBuf[nPos + 1] := DWORD_TO_BYTE(SHR(dwT, 8));
nPos := nPos + 2;

// 段 4｜厂商标识（2B LE）
dwT := DINT_TO_DWORD(nVendorId);
abyBuf[nPos] := DWORD_TO_BYTE(dwT);
abyBuf[nPos + 1] := DWORD_TO_BYTE(SHR(dwT, 8));
nPos := nPos + 2;

// 段 5｜发起方序号（4B LE）
abyBuf[nPos] := DWORD_TO_BYTE(dwOriginSerial);
abyBuf[nPos + 1] := DWORD_TO_BYTE(SHR(dwOriginSerial, 8));
abyBuf[nPos + 2] := DWORD_TO_BYTE(SHR(dwOriginSerial, 16));
abyBuf[nPos + 3] := DWORD_TO_BYTE(SHR(dwOriginSerial, 24));
nPos := nPos + 4;

// 段 6｜对齐补位（此处恒为 0：14 字节头部后接路径，偶数路径使总长天然为偶）
abyBuf[nPos] := 0;
nPos := nPos + 1;

// 段 7｜连接路径字数 + 保留字节 0
abyBuf[nPos] := DWORD_TO_BYTE(DINT_TO_DWORD(nPathLen / 2));
abyBuf[nPos + 1] := 0;
nPos := nPos + 2;

// 段 8｜连接路径
FOR i := 0 TO nPathLen - 1 DO
    abyBuf[nPos] := abyConnPath[i];
    nPos := nPos + 1;
END_FOR;

// 段 9｜整体偶数化（路径偶数时必然已偶，保留以防将来改头部长）
IF (nPos MOD 2) <> 0 THEN
    abyBuf[nPos] := 0;
    nPos := nPos + 1;
END_IF;

nLen := nPos;
FC_DL_EnipForwardCloseReqBuild := TRUE;
END_FUNCTION
