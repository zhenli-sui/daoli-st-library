(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UdsFrameSeedKeyXor
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·车辆诊断与标定
 * 功能 (Function)       :
 *   UDS 0x27 安全访问：种子有效性判定与示例密钥变换（异或掩码族）：
 *      种子全 0x00 = 已解锁（ECU 只回种子不回正响应时常见），全 0xFF = 无效/拒绝服务；
 *      其余按级别选掩码做逐字节异或（1 级 0xA5，2 级 0x5A）。
 *      真实项目里密钥算法是各家私有，本件只做"结构正确的占位实现"，
 *      平台适配时替换掩码/移位两行即可，接口与判定逻辑不变。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 14229-1（UDS 服务与 NRC）、ISO 15765-2（ISO-TP 多帧）、ASAM MCD-1 XCP v1.5（命令码与 PID）、ASAM MCD-1 CCP v2.1（CRO/DTO）、SAE J1979 / ISO 15031-5（OBD-II PID 与 DTC）、SAE J2012（DTC 编码）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 种子字节数组（1~4）、长度、安全级别 1/2；输出密钥数组与判定标志
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] aSeed            : ARRAY[1..4] OF BYTE        ｜ 种子字节
// [IN  ] nSeedLen         : INT                        ｜ 种子有效长度 1~4
// [IN  ] nLevel           : INT                        ｜ 安全级别 1 或 2
// [OUT ] aKey             : ARRAY[1..4] OF BYTE        ｜ 密钥字节
// [OUT ] bUnlocked        : BOOL                       ｜ 已解锁（种子全 0）
// [OUT ] bInvalid         : BOOL                       ｜ 种子无效（全 FF 或长度非法）
// [OUT ] bCalcOk          : BOOL                       ｜ 已算出密钥
// [LOC ] i                : INT                        ｜ 字节下标
// [LOC ] bAllZero         : BOOL                       ｜ 种子全 0
// [LOC ] bAllFF           : BOOL                       ｜ 种子全 FF
// [LOC ] bMask            : BYTE                       ｜ 当前级别掩码
// 计算口径 / formula: key[i]=seed[i] XOR mask；mask=0xA5(级1)/0x5A(级2)；全 0 已解锁，全 FF 无效
// 调用示例 / usage:
//   bOk := FC_DL_UdsFrameSeedKeyXor(aSeed := aS, nSeedLen := 4, nLevel := 1,
//           aKey => aK, bUnlocked => bU, bInvalid => bI);
//   // 期望输出: aKey[1]=0xB7 aKey[2]=0x91 aKey[3]=0xF3 aKey[4]=0xDD
// 扫描周期 / scan:  随报文到达事件处理；纯函数无状态，调用周期由通信任务决定（典型 1~10 ms）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_UdsFrameSeedKeyXor : BOOL
VAR_INPUT
    aSeed            : ARRAY[1..4] OF BYTE       ;  // 种子字节 / Seed bytes
    nSeedLen         : INT                       ;  // 种子有效长度 1~4 / Seed length
    nLevel           : INT                       ;  // 安全级别 1 或 2 / Security level
END_VAR
VAR_OUTPUT
    aKey             : ARRAY[1..4] OF BYTE       ;  // 密钥字节 / Key bytes
    bUnlocked        : BOOL                      ;  // 已解锁（种子全 0） / Already unlocked
    bInvalid         : BOOL                      ;  // 种子无效（全 FF 或长度非法） / Invalid seed
    bCalcOk          : BOOL                      ;  // 已算出密钥 / Key computed
END_VAR
VAR
    i                : INT                       ;  // 字节下标 / Byte index
    bAllZero         : BOOL                      ;  // 种子全 0 / All zero seed
    bAllFF           : BOOL                      ;  // 种子全 FF / All 0xFF seed
    bMask            : BYTE                      ;  // 当前级别掩码 / Level mask
END_VAR

bUnlocked := FALSE;
bInvalid  := FALSE;
bCalcOk   := FALSE;

IF (nSeedLen < 1) OR (nSeedLen > 4) THEN
    bInvalid := TRUE;
    aKey[1] := 16#00; aKey[2] := 16#00; aKey[3] := 16#00; aKey[4] := 16#00;
    FC_DL_UdsFrameSeedKeyXor := FALSE;
    RETURN;
END_IF;

bAllZero := TRUE;
bAllFF   := TRUE;
FOR i := 1 TO nSeedLen DO
    IF aSeed[i] <> 16#00 THEN bAllZero := FALSE; END_IF;
    IF aSeed[i] <> 16#FF THEN bAllFF := FALSE; END_IF;
END_FOR;

IF bAllZero THEN
    bUnlocked := TRUE;
ELSIF bAllFF THEN
    bInvalid := TRUE;
END_IF;

bMask := 16#A5;
IF nLevel >= 2 THEN bMask := 16#5A; END_IF;

FOR i := 1 TO 4 DO
    IF i <= nSeedLen THEN
        aKey[i] := aSeed[i] XOR bMask;
    ELSE
        aKey[i] := 16#00;
    END_IF;
END_FOR;

bCalcOk := (bUnlocked = FALSE) AND (bInvalid = FALSE);

FC_DL_UdsFrameSeedKeyXor := bCalcOk;

END_FUNCTION
