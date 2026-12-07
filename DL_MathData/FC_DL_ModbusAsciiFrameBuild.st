(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusAsciiFrameBuild
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·Modbus 报文层
 * 功能 (Function)       :
 *                         Modbus ASCII 帧组帧与 LRC 校验。ASCII 模式用可打印字符表达报文：':' 起始、每字节两位
 *                         十六进制、两字节 LRC、CR LF 结束，总长 = 1 + 2×(地址+功能+数据+1) + 2。它的价值在于
 *                         字符之间允许 1 s 间隔，适合电台、载波等低速链路；代价是报文长度翻倍。
 *                         本件只算「帧长、LRC、字符有效性」，不生成字符串——把字节转字符留给适配层，这样同一份
 *                         逻辑在 PLC 与上位机上都能用，也不会因为字符串编码差异产生假错。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         Modbus over Serial Line V1.02 第 2.5.2 节 ASCII 传输（帧结构、LRC 定义、1 s 字符间隔）、
 *                         LRC = 0x100 − (全部字节之和 mod 0x100) 的补码式；帧长与字符集检查为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数与四则运算，
 *                         零厂商私有库；不做物理层收发，只做报文语义与长度/时序计算
 * 接口约定 (Contract)   : 字节以 0~255 的 INT 传递，帧长以字符数计。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nSlaveAddr : INT  ｜ 从站地址 1~247（0 为广播）
// [IN   ] nFuncCode  : INT  ｜ 功能码 1~127
// [IN   ] nByteCount : INT  ｜ 数据字节个数 0~16
// [IN   ] aData      : ARRAY[1..16] OF INT ｜ 数据字节（0~255）
// [OUT  ] nLrc       : INT  ｜ LRC 校验字节 0~255
// [OUT  ] nCharCount : INT  ｜ 整帧字符数（含 ':' 与 CRLF）
// [OUT  ] bLrcCalcOk : BOOL ｜ LRC 计算是否在合法域内完成
// [OUT  ] nLevel     : INT  ｜ 0 合法 1 数据字节越界 2 地址或功能码非法
// [OUT  ] bBad       : BOOL ｜ 入参非法
// 计算口径 / formula:
//   参与校验字节 = 地址 + 功能 + 全部数据（不含 ':'、LRC、CRLF）
//   LRC = ((256 − (Σ mod 256)) mod 256)
//   帧字符数 = 1 + 2 × (2 + 数据字节数 + 1) + 2 = 2 × 数据字节数 + 9
// 调用示例 / usage:
//   intLrc := FC_DL_ModbusAsciiFrameBuild(nSlaveAddr := 17, nFuncCode := 3, nByteCount := 4,
//           aData := aD, nLrc => nL, nCharCount => nC,
//           bLrcCalcOk => bOv, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每构造一帧请求时），不参与周期扫描
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 字节一律按 0~255 的 INT/DINT 传递，不引入 STRING，避免编码差异
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusAsciiFrameBuild : INT
VAR_INPUT
    nSlaveAddr : INT;                  // 从站地址 [-] / Slave address
    nFuncCode  : INT;                  // 功能码 [-] / Function code
    nByteCount : INT;                  // 数据字节数 [-] / Data byte count
    aData      : ARRAY[1..16] OF INT;  // 数据字节 [-] / Data bytes
END_VAR
VAR_OUTPUT
    nLrc       : INT;    // LRC [-] / LRC checksum
    nCharCount : INT;    // 帧字符数 [-] / Frame characters
    bLrcCalcOk : BOOL;   // LRC 合法 [-] / LRC domain ok
    nLevel     : INT;    // 等级 / Level
    bBad       : BOOL;   // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_MASK : INT := 255;   // 字节掩码 [-] / byte mask
    DL_MOD  : INT := 256;   // 模数 [-] / modulus
    DL_MAXD : INT := 16;    // 数据上限 [-] / max data bytes
END_VAR
VAR
    i      : INT;    // 循环下标 [-] / loop index
    nSum   : INT;    // 字节和 [-] / byte sum
    nDat   : INT;    // 当前字节 [-] / current byte
    bOver  : BOOL;   // 越界标志 [-] / overflow flag
END_VAR

// 段 1｜预置
FC_DL_ModbusAsciiFrameBuild := 0;
nLrc := 0;
nCharCount := 0;
bLrcCalcOk := FALSE;
nLevel := 0;
bBad := FALSE;
nSum := 0;
bOver := FALSE;

// 段 2｜地址与功能码域闸（0 广播合法，248~255 保留）
IF (nSlaveAddr < 0) OR (nSlaveAddr > 247) THEN
    nLevel := 2;
    bBad := TRUE;
    RETURN;
END_IF;
IF (nFuncCode < 1) OR (nFuncCode > 127) THEN
    nLevel := 2;    // 128 以上是应答的异常位，不可作请求功能码
    bBad := TRUE;
    RETURN;
END_IF;
IF (nByteCount < 0) OR (nByteCount > DL_MAXD) THEN
    nLevel := 1;
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜累加地址、功能与数据（逐字节掩到 0~255，越界只提示不静默截断）
nSum := nSum + (nSlaveAddr AND DL_MASK);
nSum := nSum + (nFuncCode AND DL_MASK);
FOR i := 1 TO DL_MAXD DO
    IF i <= nByteCount THEN
        nDat := aData[i];
        IF (nDat < 0) OR (nDat > DL_MASK) THEN
            bOver := TRUE;    // 数据字节超出一个字节的表达范围
            nDat := nDat AND DL_MASK;
        END_IF;
        nSum := nSum + nDat;
    END_IF;
END_FOR;
IF bOver THEN
    nLevel := 1;
END_IF;

// 段 4｜LRC = 256 − (和 mod 256) 的补码，再掩到 0~255
nLrc := (DL_MOD - (nSum MOD DL_MOD)) MOD DL_MOD;
bLrcCalcOk := TRUE;

// 段 5｜帧字符数：':' + 2×(地址,功能,数据,LRC) + CR + LF
nCharCount := 1 + 2 * (2 + nByteCount + 1) + 2;

FC_DL_ModbusAsciiFrameBuild := nLrc;
END_FUNCTION
