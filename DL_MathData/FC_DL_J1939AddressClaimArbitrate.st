(*==============================================================================
 * 组件名称 (Component)  : FC_DL_J1939AddressClaimArbitrate
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·J1939 网络管理
 * 功能 (Function)       :
 *   地址声明仲裁：两台设备抢同一地址时，NAME（64 位）数值小者胜。比较必须从
 *   最高字节往下逐字节比对，不能先把 8 字节拼成两个 DINT 再比——最高位为 1 时
 *   DINT 变负，符号比较会把"大的"判成小的。同时解出制造厂代码、功能码、
 *   ECU 实例等字段，供上位机显示是谁在抢地址。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 SAE J1939-81 第 4.3 节
 *                         （NAME 64 位字段定义与地址仲裁规则）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数
 * 接口约定 (Contract)   : aRcv / aOwn 均为 8 字节、LSB 在前（byte1..byte8）
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   NAME 字段（bit 1 起）：1 位任意地址能力 / 3 位行业组 / 4 位车辆系统实例 /
//   7 位车辆系统 / 1 位保留 / 8 位功能 / 5 位功能实例 / 3 位 ECU 实例 /
//   11 位制造厂代码 / 21 位识别号，合计 64 位
// 计算口径 / formula:
//   制造厂代码 = byte1 + (byte2 AND 7)*256   （11 位，跨两字节）
//   功能码 = byte6 ；ECU 实例 = (byte4 / 32) MOD 8（bit30..32 落在 byte4 高位）
// 调用示例 / usage:
//   bOwnWin := FC_DL_J1939AddressClaimArbitrate(aRcv := aOther, aOwn := aMine,
//               bWin => bWin, nRcvMfr => nMfr);
// 扫描周期 / 每收到一帧 Address Claimed（PGN 60928）调用一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_J1939AddressClaimArbitrate : BOOL
VAR_INPUT
    aRcv : ARRAY[1..8] OF INT;   // 对方 NAME
    aOwn : ARRAY[1..8] OF INT;   // 本方 NAME
END_VAR
VAR_OUTPUT
    bWin      : BOOL;   // 本方胜出（NAME 更小）
    bTie      : BOOL;   // 完全相同（配置复制导致的撞名）
    nRcvMfr   : INT;    // 对方制造厂代码 [0..2047]
    nRcvFunc  : INT;    // 对方功能码 [0..255]
    nRcvEcu   : INT;    // 对方 ECU 实例 [0..7]
END_VAR
VAR
    i : INT;
    nIdx : INT;
    bDecided : BOOL;
END_VAR

// 段 1｜预置
bWin := FALSE;
bTie := FALSE;
nRcvMfr := 0;
nRcvFunc := 0;
nRcvEcu := 0;

// 段 2｜字节范围守卫
FOR i := 1 TO 8 DO
    IF (aRcv[i] < 0) OR (aRcv[i] > 255) OR (aOwn[i] < 0) OR (aOwn[i] > 255) THEN
        FC_DL_J1939AddressClaimArbitrate := FALSE;
        RETURN;
    END_IF;
END_FOR;

// 段 3｜高位优先比较（MSB -> LSB）
bDecided := FALSE;
FOR i := 1 TO 8 DO
    nIdx := 9 - i;                       // 8,7,...,1
    IF NOT bDecided THEN
        IF aRcv[nIdx] < aOwn[nIdx] THEN
            bWin := FALSE;               // 对方更小，对方胜
            bDecided := TRUE;
        ELSIF aRcv[nIdx] > aOwn[nIdx] THEN
            bWin := TRUE;
            bDecided := TRUE;
        END_IF;
    END_IF;
END_FOR;
IF NOT bDecided THEN
    bTie := TRUE;                        // 8 字节全等
END_IF;

// 段 4｜字段解出
nRcvMfr := aRcv[1] + (aRcv[2] AND 7) * 256;
nRcvEcu := (aRcv[4] / 32) MOD 8;
nRcvFunc := aRcv[6];
FC_DL_J1939AddressClaimArbitrate := TRUE;
END_FUNCTION
