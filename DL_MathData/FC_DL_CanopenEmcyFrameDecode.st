(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CanopenEmcyFrameDecode
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·CANopen 帧层
 * 功能 (Function)       :
 *   EMCY（紧急报文）解析：16 位错误码分高低字节，低 8 位为具体错误码、高 8 位为
 *   附加信息（错误类别/厂商自定义），第 3 字节为错误寄存器，其余 5 字节为厂商段。
 *   现场只看「有无 EMCY」而不看错误寄存器，会把通信类错误（bit4）当设备故障去换板。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CiA 301 V4.2.0 CANopen Application Layer and Communication Profile（SDO 分段传输第 7.2.4 节、PDO 映射第 7.2.2 节、EMCY 第 7.2.7 节、NMT 第 7.2.8 节、SYNC 第 7.2.5 节、LSS 第 7.2.10 节、预定义连接集 COB-ID 分配第 7.1.2 节）；CiA 302 附加协议；ISO 11898-1 数据链路层
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数与位运算，
 *                         零厂商私有库；不碰硬件收发，只做报文语义与字段换算
 * 接口约定 (Contract)   : 字节一律用 0~255 的 INT 传递，不引入 BYTE/STRING，
 *                         避免各平台字节序与编码差异；越界返回确定值并置无效位
 * 轮次 (Round)          : AUTHOR-R137 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   err_code = nCodeHi·256 + nCodeLo；err_reg 位：bit0 一般错误、bit4 通信错误、
//   bit5 设备规范错误、bit6 厂商错误；厂商段长度 = 5（标准）或 0（仅错误码+寄存器）
// 调用示例 / usage:
//   nLo := FC_DL_CanopenEmcyFrameDecode(nCodeHi := 16#81, nCodeLo := 16#30,
//          nErrReg := 16#11, nFrameBytes := 8, nCodeLow => nC, nClass => nCls,
//          bCommError => bComm, nManuBytes => nM, bValid => bOk);
// 扫描周期 / 事件触发（每收到一帧调用一次；纯函数无状态，不依赖调用节拍）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CanopenEmcyFrameDecode : INT
VAR_INPUT
    nCodeHi     : INT;   // 错误码高字节 [0..255]
    nCodeLo     : INT;   // 错误码低字节 [0..255]
    nErrReg     : INT;   // 错误寄存器 [0..255]
    nFrameBytes : INT;   // 实收字节（8 或 3）[3..8]
END_VAR
VAR_OUTPUT
    nCodeLow     : INT;    // 具体错误码 [0..255]
    nClass       : INT;    // 附加信息/类别 [0..255]
    nErrRegOut   : INT;    // 错误寄存器原值
    bCommError   : BOOL;   // 通信类错误（bit4）
    nManuBytes   : INT;    // 厂商段字节数 [0..5]
    bValid       : BOOL;   // 帧合法 / valid
END_VAR

// 段 1｜预置
nCodeLow := 0;
nClass := 0;
nErrRegOut := 0;
bCommError := FALSE;
nManuBytes := 0;
bValid := FALSE;

// 段 2｜范围闸
IF (nCodeHi < 0) OR (nCodeHi > 255) OR (nCodeLo < 0) OR (nCodeLo > 255) THEN
    RETURN;
END_IF;
IF (nErrReg < 0) OR (nErrReg > 255) THEN
    RETURN;
END_IF;
IF (nFrameBytes < 3) OR (nFrameBytes > 8) THEN
    RETURN;
END_IF;

// 段 3｜码分解与错误寄存器
nCodeLow := nCodeLo;
nClass := nCodeHi;
nErrRegOut := nErrReg;
bCommError := (nErrReg AND 16) <> 0;    // bit4 通信错误
nManuBytes := nFrameBytes - 3;
IF nManuBytes > 5 THEN
    nManuBytes := 5;
END_IF;
bValid := TRUE;
FC_DL_CanopenEmcyFrameDecode := nCodeLow;
END_FUNCTION
