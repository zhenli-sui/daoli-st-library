(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusMaskWriteApply
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·Modbus 寄存器写
 * 功能 (Function)       :
 *   计算「掩码写寄存器」（功能码 0x16）的目标值，并回答"这组掩码到底改了哪几位"。
 *   规范公式：Result = (Current AND And_Mask) OR (Or_Mask AND (NOT And_Mask))
 *   注意 NOT 是对整个数据宽度取反，不是对 And_Mask 取反——实现时若直接写
 *   NOT And_Mask 再用窄整型截断，某些平台会得到高位全 1 的负值，写出 0xFFFF
 *   的高位垃圾。本件用 XOR 16#FFFF 求反掩码，宽度钉死在 16 位。
 *   第二个易错点：Or_Mask 中被 And_Mask 屏蔽掉的位是被"静默丢弃"的，从站不报错。
 *   如果上位机以为这些位生效，会出现"写了不生效但通信正常"的幽灵故障，
 *   因此单独输出 nIgnoredBits 与 bMaskConsistent 供写入前拦截。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus 应用协议规范
 *                         V1.1b3 第 6.16 节（0x16 Mask Write Register）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 INT/BOOL
 * 接口约定 (Contract)   : 只算值，不发报文；调用方负责把 nResult 打包进 PDU
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nCur    : INT ｜ 寄存器当前值 0..65535（负值按无符号 16 位处理前先钳位）
// [IN ] nAndMsk : INT ｜ AND 掩码：该位为 1 才保留原值
// [IN ] nOrMsk  : INT ｜ OR 掩码：该位为 1 且 AND 掩码允许时置 1
// [OUT] nResult : INT ｜ 合成后的目标值
// [OUT] bMaskConsistent : BOOL｜ Or 掩码未越过 And 掩码（无被静默丢弃的位）
// [OUT] nIgnoredBits    : INT ｜ 被丢弃的 Or 置位比特个数
// [OUT] nChangedBits    : INT ｜ 与当前值相比实际翻转的比特个数
// [OUT] bNoOp           : BOOL｜ 合成结果等于当前值（写了个寂寞，可跳过发送）
// 计算口径 / formula: nInv = nAndMsk XOR 16#FFFF；nResult = (nCur AND nAndMsk) OR (nOrMsk AND nInv)
// 调用示例 / usage:
//   bOk := FC_DL_ModbusMaskWriteApply(nCur := 16#00F0, nAndMsk := 16#FFF0,
//            nOrMsk := 16#000F, nResult => nRes, bMaskConsistent => bMc,
//            nIgnoredBits => nIg, nChangedBits => nCh, bNoOp => bNo);
//   // 本示例 nIg=4（低 4 位被 AND 掩码挡住），bMc=FALSE → 应在发送前告警
// 扫描周期 / scan:  每次掩码写前调用；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusMaskWriteApply : BOOL
VAR_INPUT
    nCur    : INT;
    nAndMsk : INT;
    nOrMsk  : INT;
END_VAR
VAR_OUTPUT
    nResult       : INT;
    bMaskConsistent : BOOL;
    nIgnoredBits  : INT;
    nChangedBits  : INT;
    bNoOp         : BOOL;
END_VAR
VAR
    nC   : INT;
    nA   : INT;
    nO   : INT;
    nInv : INT;
    nRes : INT;
    nT   : INT;
    i    : INT;
END_VAR

nResult        := 0;
bMaskConsistent := TRUE;
nIgnoredBits   := 0;
nChangedBits   := 0;
bNoOp          := FALSE;

// 段 1｜钳位到 16 位无符号域：负值不拒绝，按 16 位补码解释（现场存的是 WORD）
nC := nCur;
IF nC < 0 THEN
    nC := nC + 65536;
END_IF;
nA := nAndMsk;
IF nA < 0 THEN
    nA := nA + 65536;
END_IF;
nO := nOrMsk;
IF nO < 0 THEN
    nO := nO + 65536;
END_IF;
IF (nC > 65535) OR (nA > 65535) OR (nO > 65535) THEN
    FC_DL_ModbusMaskWriteApply := FALSE;
    RETURN;
END_IF;

// 段 2｜求反掩码：XOR 全 1，宽度锁 16 位（不要用 NOT，避免窄整型符号扩展）
nInv := nA XOR 16#FFFF;

// 段 3｜合成
nRes := (nC AND nA) OR (nO AND nInv);
nResult := nRes;

// 段 4｜被丢弃位与被翻转位统计：权值逐位翻倍（wT 从 1 起，16 次后自然溢出 16 位域）
nT := 1;
FOR i := 0 TO 15 DO
    IF ((nO AND nT) <> 0) AND ((nA AND nT) = 0) THEN
        nIgnoredBits := nIgnoredBits + 1;
    END_IF;
    IF ((nC AND nT) <> 0) <> ((nRes AND nT) <> 0) THEN
        nChangedBits := nChangedBits + 1;
    END_IF;
    nT := nT * 2;
END_FOR;

bMaskConsistent := (nIgnoredBits = 0);
bNoOp          := (nRes = nC);
FC_DL_ModbusMaskWriteApply := TRUE;
END_FUNCTION
