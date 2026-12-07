(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipCipPathSegmentEncode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·EtherNet/IP
 * 功能 (Function)       :
 *   CIP 报文路径（EPATH）逻辑段编码：类 / 实例 / 属性 三种段的 8 位与 16 位形态。
 *   ① 8 位段是「段类型 + 1 字节值」，16 位段是「段类型|0x01 + 2 字节值」，且 16 位
 *      形态必须**补齐到偶数字节**——少写补位会让后面的段整体错位一字节，对端读到的
 *      类号是对的、实例号却莫名变成 0，这类错最难查；
 *   ② 段类型码：类 0x20/0x21、实例 0x24/0x25、属性 0x30/0x31（末位 1 表 16 位）；
 *      低 5 位是"逻辑段"标识，改名不能改这 5 位；
 *   ③ 选 8 位还是 16 位由值域决定（≤255 用 8 位），不要一律用 16 位——多 2 字节
 *      会让对小缓冲区的对端直接回 0x0013 报文过长。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA《EtherNet/IP Adaptation
 *                         of CIP》Vol 1 第 2-4.1 节（EPATH 逻辑段：8-bit/16-bit
 *                         段类型码与字节对齐规则）、第 2-4.2 节（段序约定）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/DWORD
 * 接口约定 (Contract)   : nKind 取 1/2/3；abyBuf ≥ 4 字节；nLen 返回 2 或 4
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nKind  : INT  ｜ 1=类 2=实例 3=属性（其他值判坏）
// [IN ] nValue : DINT ｜ 段值 0..65535
// [IN_OUT] abyBuf : ARRAY[0..3] OF BYTE ｜ 输出段
// [OUT] nLen   : INT  ｜ 段字节数（2 或 4，含补齐）
// [OUT] bWide  : BOOL ｜ 是否走了 16 位形态
// [OUT] bBad   : BOOL ｜ 段类别非法 / 值越界
// [RET] 成功   : BOOL
// 计算口径 / formula: ≤255 → [TYPE, V]（2 字节）；>255 → [TYPE|1, VL, VH, 0x00]（4 字节，末字节补位）
// 调用示例 / usage:
//   bOk := FC_DL_EnipCipPathSegmentEncode(nKind := 1, nValue := 16#04,
//            abyBuf := aSeg, nLen => nL, bWide => bW, bBad => bB);   // → 20 04
// 扫描周期 / scan:  每拼一次路径调用一次；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EnipCipPathSegmentEncode : BOOL
VAR_INPUT
    nKind  : INT;         // 段类别 / Segment kind
    nValue : DINT;        // 段值 / Segment value
END_VAR
VAR_IN_OUT
    abyBuf : ARRAY[0..3] OF BYTE;   // 输出段 / Output segment
END_VAR
VAR_OUTPUT
    nLen   : INT;         // 段长度 / Segment length
    bWide  : BOOL;        // 16 位形态 / Wide form
    bBad   : BOOL;        // 入参非法 / Bad input
END_VAR
VAR
    nType  : INT;         // 段类型码 / Segment type code
    dwVal  : DWORD;       // 值无符号化 / Value as DWORD
END_VAR
VAR CONSTANT
    DL_CLASS_8  : INT := 16#20;   // 类 8 位 / Class 8-bit
    DL_INST_8   : INT := 16#24;   // 实例 8 位 / Instance 8-bit
    DL_ATTR_8   : INT := 16#30;   // 属性 8 位 / Attribute 8-bit
    DL_VAL_MAX  : DINT := 65535;  // 值上限 / Max value
END_VAR

FC_DL_EnipCipPathSegmentEncode := FALSE;
nLen := 0; bWide := FALSE; bBad := FALSE;
abyBuf[0] := 0; abyBuf[1] := 0; abyBuf[2] := 0; abyBuf[3] := 0;

// 段 1｜段类别映射（只支持三种逻辑段，物理段/端口段不在此件职责内）
CASE nKind OF
    1: nType := DL_CLASS_8;
    2: nType := DL_INST_8;
    3: nType := DL_ATTR_8;
ELSE
    bBad := TRUE;
    RETURN;
END_CASE;

// 段 2｜值域校验
IF (nValue < 0) OR (nValue > DL_VAL_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;

dwVal := DINT_TO_DWORD(nValue);

// 段 3｜窄形态：1 字节值，共 2 字节
IF nValue <= 255 THEN
    abyBuf[0] := DWORD_TO_BYTE(DINT_TO_DWORD(nType));
    abyBuf[1] := DWORD_TO_BYTE(dwVal);
    nLen := 2;
    FC_DL_EnipCipPathSegmentEncode := TRUE;
    RETURN;
END_IF;

// 段 4｜宽形态：类型末位置 1，2 字节值小端，再补 1 字节使总长偶数
abyBuf[0] := DWORD_TO_BYTE(DINT_TO_DWORD(nType OR 1));
abyBuf[1] := DWORD_TO_BYTE(dwVal);
abyBuf[2] := DWORD_TO_BYTE(SHR(dwVal, 8));
abyBuf[3] := 0;
nLen := 4;
bWide := TRUE;
FC_DL_EnipCipPathSegmentEncode := TRUE;
END_FUNCTION
