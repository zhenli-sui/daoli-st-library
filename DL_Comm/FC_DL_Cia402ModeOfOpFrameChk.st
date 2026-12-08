(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Cia402ModeOfOpFrameChk
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   CiA 402 运行模式（0x6060）合法性校验与模式切换前置条件检查。
 *   合法模式：1 位置、3 速度、4 转矩、6 回零、7 插补位置、8 循环同步位置。
 *   切换前置：必须处于 Operation enabled 或 Switch on disabled，且无故障位。
 *   在 Operation enabled 下直接换模式会触发跟随误差，本件给出告警位供上层决定是否先停机。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CiA 402-2 运行模式编码与切换时序的公开描述
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 模式号 -128..127；状态编号沿用状态字解码件 1..8；输出合法性、允许切换位、风险位
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nMode            : INT    ｜ 目标运行模式 0x6060
// [IN  ] nCurState        : INT    ｜ 当前状态 1..8
// [IN  ] bFaultActive     : BOOL   ｜ 故障位有效
// [OUT ] bModeValid       : BOOL   ｜ 模式编码合法
// [OUT ] bMaySwitch       : BOOL   ｜ 当前状态允许切换
// [OUT ] bLiveSwitchRisk  : BOOL   ｜ 在使能态直接切换（有跟随误差风险）
// [OUT ] bOk              : BOOL   ｜ 检查完成
// 计算口径 / formula: valid = mode in {1,3,4,6,7,8}；may = (state==5 or state==2) and not fault；risk = state==5
// 调用示例 / usage:
//   bOk := FC_DL_Cia402ModeOfOpFrameChk(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次链路诊断/参数变更后调用一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Cia402ModeOfOpFrameChk : BOOL
VAR_INPUT
    nMode          : INT    ;  // 目标运行模式 0x6060
    nCurState      : INT    ;  // 当前状态 1..8
    bFaultActive   : BOOL   ;  // 故障位有效

END_VAR
VAR_OUTPUT
    bModeValid     : BOOL   ;  // 模式编码合法
    bMaySwitch     : BOOL   ;  // 当前状态允许切换
    bLiveSwitchRisk : BOOL   ;  // 在使能态直接切换（有跟随误差风险）
    bOk            : BOOL   ;  // 检查完成

END_VAR
VAR CONSTANT
    DL_402_ST_OPEN : INT    := 5            ;  // Operation enabled 状态编号
    DL_402_ST_SWDIS : INT    := 2            ;  // Switch on disabled 状态编号

END_VAR
    bOk := FALSE;
    bModeValid := FALSE;
    bMaySwitch := FALSE;
    bLiveSwitchRisk := FALSE;

    // 模式编码合法性：0 表示未设定，其余按 DS402 已定义集合
    IF (nMode = 1) OR (nMode = 3) OR (nMode = 4) OR (nMode = 6) OR (nMode = 7) OR (nMode = 8) THEN
        bModeValid := TRUE;
    END_IF;

    // 切换窗口：只在未使能或已使能两个稳定态开放，中间过渡态拒绝
    IF (nCurState = DL_402_ST_OPEN) OR (nCurState = DL_402_ST_SWDIS) THEN
        bMaySwitch := TRUE;
    END_IF;

    // 故障有效期间任何模式切换都无效，驱动会忽略并保持故障反应
    IF bFaultActive THEN
        bMaySwitch := FALSE;
    END_IF;

    // 使能态换模式：位置/速度互切会造成给定跳变，标风险但不禁止
    IF (nCurState = DL_402_ST_OPEN) AND bModeValid THEN
        bLiveSwitchRisk := TRUE;
    END_IF;

    bOk := TRUE;
    FC_DL_Cia402ModeOfOpFrameChk := bOk;
END_FUNCTION
