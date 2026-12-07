(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OcppFrameTypeClassify
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B4 通信·协议·数据格式（SunSpec Modbus / OCPP 充电桩）
 * 功能 (Function)       :
 *   OCPP 报文类型判定：JSON 数组首元素 2/3/4 分别对应 CALL / CALLRESULT / CALLERROR。
 *   桩与后台的握手就是靠这个数，判错会把"错误应答"当请求处理，进而重复下发。
 * 溯源 (Origin)         : 道莅自研 · 依据 OCPP 1.6J 第 4 节 RPC 框架（MessageTypeNumber）与 OCPP 2.0.1 兼容
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 输入为报文首字节序列（BYTE 数组，跳过前导空白）
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
//   anBuf  报文缓冲区
//   nLen   有效长度
//   nPos   起始扫描位置
// 计算口径 / formula:
//   跳过 0x20/0x09/0x0A/0x0D，读第一个非空白字节
//   '[' (0x5B) → 进入数组；其后紧邻的数字字符 2/3/4 即类型
//   非 JSON 对象 → 返回 0（无效），由调用方丢弃而非猜测
// 调用示例 / usage:
//   nType := FC_DL_OcppFrameTypeClassify(anBuf := aRx, nLen := 96, nPos := 0, bBad => bBad);
// 扫描周期 / 每条报文一次（收帧完成时）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OcppFrameTypeClassify : INT
VAR_INPUT
    anBuf : ARRAY[0..255] OF BYTE;  // 报文
    nLen  : INT;                    // 长度
    nPos  : INT;                    // 起点
END_VAR
VAR_OUTPUT
    bBad  : BOOL;                   // TRUE = 不是合法 JSON 数组头
    nKey  : INT;                    // 报文中出现的首字段名位置（保留）
END_VAR
VAR CONSTANT
    DL_5B : INT := 91;   // '['
    DL_50 : INT := 50;   // '2'
    DL_44 : INT := 52;   // '4'
    DL_30 : INT := 48;   // '0'
END_VAR
VAR
    i     : INT;
    nCh   : INT;
    bArr  : BOOL;
    nRes  : INT;
END_VAR

// 段 1｜预置
bBad := FALSE;
nKey := -1;
bArr := FALSE;
nRes := 0;

// 段 2｜扫描
IF (nLen > 0) AND (nPos >= 0) AND (nPos < nLen) THEN
    FOR i := nPos TO nLen - 1 DO
        nCh := BYTE_TO_INT(anBuf[i]);
        IF (nCh = 32) OR (nCh = 9) OR (nCh = 10) OR (nCh = 13) THEN
            ;  // 空白跳过
        ELSIF NOT bArr THEN
            IF nCh = DL_5B THEN
                bArr := TRUE;
            ELSE
                bBad := TRUE;
                EXIT;
            END_IF;
        ELSE
            IF (nCh >= DL_30) AND (nCh <= DL_44) THEN
                nRes := nCh - DL_30;
            ELSE
                bBad := TRUE;
            END_IF;
            EXIT;
        END_IF;
    END_FOR;
ELSE
    bBad := TRUE;
END_IF;

// 段 3｜只接受 2/3/4
IF (nRes < DL_50) OR (nRes > DL_44) THEN
    bBad := TRUE;
    nRes := 0;
END_IF;
FC_DL_OcppFrameTypeClassify := nRes;
END_FUNCTION
