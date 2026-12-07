(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EcatAlStatusFrameDecode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Algo ｜ 桶 B4 通信·协议·数据格式（工业以太网与现场总线帧层）
 * 功能 (Function)       :
 *   EtherCAT 从站 AL Status / AL Status Code 字段判读。
 *     AL Status 低 4 位为状态机当前态（1=Init、2=PreOP、4=SafeOP、8=OP），
 *     bit4 为错误指示（Error Ind）；AL Status Code 给出具体错误原因代码。
 *     为什么必须把"状态"和"错误码"分开报：从站停在 SafeOP 且 Error Ind=0 时，
 *     往往是主站还没发 OP 请求（配置未下发），不是从站故障，
 *     两者的处置完全不同（查配置 vs 查从站），混报会导致换错件。
 *     本件只解码，不做状态迁移。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61158 / IEC 61784 系列现场总线类型定义（Type 12 EtherCAT、Type 10 PROFINET、Type 3 PROFIBUS DP、Type 16 Sercos III、CPF 8 CC-Link）与 ETG.1000、PI 规范、CLPA 规范公开字段定义；只取规范常数与字段位宽，不复制第三方实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : AL Status / AL Status Code 均为 16 位；状态只认 1/2/4/8
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] wAlStatus      : WORD                   ｜ AL 状态字
// [IN  ] wAlStatusCode  : WORD                   ｜ AL 状态码
// [OUT ] nState         : INT                    ｜ 状态机态：1 Init / 2 PreOP / 4 SafeOP / 8 OP
// [OUT ] bErrorInd      : BOOL                   ｜ 错误指示位（bit4）
// [OUT ] bStateValid    : BOOL                   ｜ 状态值属合法四态
// [OUT ] nErrCode       : INT                    ｜ 状态码原始值
// [OUT ] bOpReached     : BOOL                   ｜ 已进入 OP
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// 计算口径 / formula: state = status AND 0x0F ；errInd = status AND 0x10 ；code = statusCode
// 调用示例 / usage:
//   bV := FC_DL_EcatAlStatusFrameDecode(wAlStatus := 16#0004, wAlStatusCode := 16#001D,
//             nState => nS, bErrorInd => bE, bStateValid => bV2, nErrCode => nC, bOpReached => bO, bOk => bOk);
//     // 停在 SafeOP（4），错误指示未置位，状态码 0x1D → 主站未请求 OP
// 扫描周期 / scan:  状态机迁移前后与故障时各一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EcatAlStatusFrameDecode : BOOL
VAR_INPUT
    wAlStatus      : WORD                  ;  // AL 状态字 / AL status word
    wAlStatusCode  : WORD                  ;  // AL 状态码 / AL status code
END_VAR
VAR_OUTPUT
    nState         : INT                   ;  // 状态机态：1 Init / 2 PreOP / 4 SafeOP / 8 OP / EtherCAT state
    bErrorInd      : BOOL                  ;  // 错误指示位（bit4） / Error indicator bit
    bStateValid    : BOOL                  ;  // 状态值属合法四态 / State value is one of the four legal states
    nErrCode       : INT                   ;  // 状态码原始值 / Raw status code
    bOpReached     : BOOL                  ;  // 已进入 OP / Operational state reached
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR CONSTANT
    DL_AL_ST_MASK        : WORD       := 16#000F       ;  // 状态低四位掩码 / State nibble mask
    DL_AL_ERR_BIT        : WORD       := 16#0010       ;  // 错误指示位掩码 / Error indicator mask
    DL_AL_INIT           : INT        := 1             ;  // Init 态 / Init state
    DL_AL_PREOP          : INT        := 2             ;  // PreOP 态 / Pre-operational state
    DL_AL_SAFEOP         : INT        := 4             ;  // SafeOP 态 / Safe-operational state
    DL_AL_OP             : INT        := 8             ;  // OP 态 / Operational state
END_VAR

(* 段 0：出口预置 *)
FC_DL_EcatAlStatusFrameDecode := FALSE;
bOk := FALSE; bErrorInd := FALSE; bStateValid := FALSE; bOpReached := FALSE;
nState := 0; nErrCode := 0;

(* 段 1：全域闸（状态字与状态码不做范围限制，只校验状态字非全 1 保留值） *)
IF wAlStatus = 16#FFFF THEN RETURN; END_IF;                             // 全 1 为无效读回 / All ones means invalid read

(* 段 2：解码 *)
nState := WORD_TO_INT(wAlStatus AND DL_AL_ST_MASK);                     // 低四位状态 / Low nibble state
bErrorInd := (wAlStatus AND DL_AL_ERR_BIT) <> 16#0000;                  // bit4 错误指示 / Error indicator
nErrCode := WORD_TO_INT(wAlStatusCode);                                 // 状态码 / Status code
bStateValid := (nState = DL_AL_INIT) OR (nState = DL_AL_PREOP)
               OR (nState = DL_AL_SAFEOP) OR (nState = DL_AL_OP);       // 四态合法 / Four legal states
bOpReached := nState = DL_AL_OP;                                        // 是否到 OP / Operational reached
bOk := TRUE;
FC_DL_EcatAlStatusFrameDecode := bOk;

END_FUNCTION
