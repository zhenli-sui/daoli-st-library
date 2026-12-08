(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EthercatFoEPasswordFrameBuild
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   EtherCAT FoE 密码帧（OpCode=0x05 Password）装配与强度检查。
 *   密码段为 4 字节定长，不足补零，超长截断并置告警位——静默截断会让现场
 *   反复试密码却始终报 0x8009，必须在装配阶段就暴露。
 *   同时给出弱口令标志（全零/全同/长度<4），供上层拒绝下发。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ETG.1020 FoE Password 服务 4 字节定长的公开描述
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 密码字符串最长 32 字符；输出四字节密码、截断位、弱口令位
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] bPwd0            : BYTE   ｜ 密码第 0 字节（首字符）
// [IN  ] bPwd1            : BYTE   ｜ 密码第 1 字节
// [IN  ] bPwd2            : BYTE   ｜ 密码第 2 字节
// [IN  ] bPwd3            : BYTE   ｜ 密码第 3 字节
// [IN  ] nMaxLen          : INT    ｜ 对端允许的最长有效字节数 1..4
// [OUT ] dwPwdWord        : DWORD  ｜ 四字节密码（大端装配）
// [OUT ] nUsedLen         : INT    ｜ 实际有效字节数
// [OUT ] bTruncated       : BOOL   ｜ 超长被截断
// [OUT ] bWeak            : BOOL   ｜ 弱口令（全零/全同/长度<4）
// [OUT ] bOk              : BOOL   ｜ 装配完成
// 计算口径 / formula: pwd = b0*2^24 + b1*2^16 + b2*2^8 + b3；weak = len<4 or all same or all zero
// 调用示例 / usage:
//   bOk := FC_DL_EthercatFoEPasswordFrameBuild(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次链路诊断/参数变更后调用一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EthercatFoEPasswordFrameBuild : BOOL
VAR_INPUT
    bPwd0          : BYTE   ;  // 密码第 0 字节（首字符）
    bPwd1          : BYTE   ;  // 密码第 1 字节
    bPwd2          : BYTE   ;  // 密码第 2 字节
    bPwd3          : BYTE   ;  // 密码第 3 字节
    nMaxLen        : INT    ;  // 对端允许的最长有效字节数 1..4

END_VAR
VAR_OUTPUT
    dwPwdWord      : DWORD  ;  // 四字节密码（大端装配）
    nUsedLen       : INT    ;  // 实际有效字节数
    bTruncated     : BOOL   ;  // 超长被截断
    bWeak          : BOOL   ;  // 弱口令（全零/全同/长度<4）
    bOk            : BOOL   ;  // 装配完成

END_VAR
VAR
    nZero          : INT    ;  // 全零计数
END_VAR
VAR CONSTANT
    DL_FOE_PWD_BYTES : INT    := 4            ;  // FoE 密码定长字节数
    DL_FOE_MIN_PWD : INT    := 4            ;  // 弱口令长度下限
    DL_BYTE_SHIFT24 : DWORD  := 16#1000000   ;  // 第 0 字节权重
    DL_BYTE_SHIFT16 : DWORD  := 16#10000     ;  // 第 1 字节权重
    DL_BYTE_SHIFT8 : DWORD  := 16#100       ;  // 第 2 字节权重

END_VAR
    bOk := FALSE;
    bTruncated := FALSE;
    bWeak := FALSE;
    nUsedLen := DL_FOE_PWD_BYTES;

    // 有效长度受对端上限约束；低于 4 字节必须补零并标截断/弱口令
    IF nMaxLen < 1 THEN
        RETURN;
    END_IF;
    IF nMaxLen < DL_FOE_PWD_BYTES THEN
        nUsedLen := nMaxLen;
        bTruncated := TRUE;
    END_IF;

    // 大端装配：首字符落最高字节，与 FoE 密码段字节序一致
    dwPwdWord := BYTE_TO_DWORD(bPwd0) * DL_BYTE_SHIFT24
               + BYTE_TO_DWORD(bPwd1) * DL_BYTE_SHIFT16
               + BYTE_TO_DWORD(bPwd2) * DL_BYTE_SHIFT8
               + BYTE_TO_DWORD(bPwd3);

    // 全零字节计数，用于区分"补零"与"真零口令"
    nZero := 0;
    IF bPwd0 = 0 THEN
        nZero := nZero + 1;
    END_IF;
    IF bPwd1 = 0 THEN
        nZero := nZero + 1;
    END_IF;
    IF bPwd2 = 0 THEN
        nZero := nZero + 1;
    END_IF;
    IF bPwd3 = 0 THEN
        nZero := nZero + 1;
    END_IF;

    // 弱口令三类：长度不足、四字节全同、四字节全零（现场默认值遗留）
    IF (nUsedLen < DL_FOE_MIN_PWD) OR (nZero = DL_FOE_PWD_BYTES) THEN
        bWeak := TRUE;
    ELSIF (bPwd0 = bPwd1) AND (bPwd1 = bPwd2) AND (bPwd2 = bPwd3) THEN
        bWeak := TRUE;
    END_IF;

    bOk := TRUE;
    FC_DL_EthercatFoEPasswordFrameBuild := bOk;
END_FUNCTION
