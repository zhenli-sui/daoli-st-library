(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EthercatFoEErrorCodeFrameDecode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   EtherCAT FoE 错误码（ErrorCode 字段）解码为原因类别与处置建议。
 *   已定义码：0x8001 不支持、0x8002 忙、0x8003 文件名错、0x8004 无此文件、
 *   0x8005 访问冲突、0x8006 磁盘满、0x8007 已存在、0x8008 加载失败、0x8009 无效密码。
 *   处置分四类：重试、改名重传、清空间、人工介入（密码/固件不匹配）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ETG.1020 FoE 错误码表公开描述
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 错误码 16 位任意；输出类别 0..9、是否可重试、建议动作 1..4
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] wErrCode         : WORD   ｜ FoE ErrorCode
// [OUT ] nReason          : INT    ｜ 0 无错/1..9 对应码尾号
// [OUT ] bRetryable       : BOOL   ｜ 可自动重试
// [OUT ] nAction          : INT    ｜ 1 重试/2 改名重传/3 清空间/4 人工介入
// [OUT ] bOk              : BOOL   ｜ 解码完成
// 计算口径 / formula: match 0x8001..0x8009；busy/disk full 可重试，password/load fail 需人工
// 调用示例 / usage:
//   bOk := FC_DL_EthercatFoEErrorCodeFrameDecode(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次链路诊断/参数变更后调用一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EthercatFoEErrorCodeFrameDecode : BOOL
VAR_INPUT
    wErrCode       : WORD   ;  // FoE ErrorCode

END_VAR
VAR_OUTPUT
    nReason        : INT    ;  // 0 无错/1..9 对应码尾号
    bRetryable     : BOOL   ;  // 可自动重试
    nAction        : INT    ;  // 1 重试/2 改名重传/3 清空间/4 人工介入
    bOk            : BOOL   ;  // 解码完成

END_VAR
VAR CONSTANT
    DL_FOE_E_NONE  : WORD   := 16#0000      ;  // 无错误

END_VAR
    bOk := FALSE;
    nReason := 0;
    bRetryable := FALSE;
    nAction := 4;

    // 0 表示上一帧成功，无错误可解
    IF wErrCode = DL_FOE_E_NONE THEN
        bOk := TRUE;
        FC_DL_EthercatFoEErrorCodeFrameDecode := bOk;
        RETURN;
    END_IF;

    CASE wErrCode OF
        16#8001: nReason := 1; bRetryable := FALSE; nAction := 4;   // 不支持的服务
        16#8002: nReason := 2; bRetryable := TRUE;  nAction := 1;   // 忙：稍后重试
        16#8003: nReason := 3; bRetryable := FALSE; nAction := 2;   // 文件名错：改名重传
        16#8004: nReason := 4; bRetryable := FALSE; nAction := 2;   // 无此文件
        16#8005: nReason := 5; bRetryable := FALSE; nAction := 4;   // 访问冲突
        16#8006: nReason := 6; bRetryable := TRUE;  nAction := 3;   // 磁盘满：清空间后重试
        16#8007: nReason := 7; bRetryable := FALSE; nAction := 2;   // 已存在：改名
        16#8008: nReason := 8; bRetryable := FALSE; nAction := 4;   // 加载失败：固件不匹配
        16#8009: nReason := 9; bRetryable := FALSE; nAction := 4;   // 无效密码
    ELSE
        nReason := 0;
        bRetryable := FALSE;
        nAction := 4;
    END_CASE;

    // 未定义码一律按人工介入处理，不做自动重试以免反复刷写 Flash
    bOk := TRUE;
    FC_DL_EthercatFoEErrorCodeFrameDecode := bOk;
END_FUNCTION
