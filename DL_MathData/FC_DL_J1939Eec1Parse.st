(*==============================================================================
 * 组件名称 (Component)  : FC_DL_J1939Eec1Parse
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·J1939 发动机参数组
 * 功能 (Function)       :
 *   解析 EEC1（PGN 61444）发动机电子控制参数组：转速 0.125 rpm/bit、
 *   实际扭矩与驾驶员需求扭矩 -125 % 偏移、启停模式与扭矩模式各占 4 位。
 *   扭矩偏移 -125 漏加会把"零扭矩"读成 -125 %，进而让整车功率平衡表整体偏
 *   125 %，是最典型的一类量纲错。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 SAE J1939-71 第 5.3.7 节
 *                         EEC1 参数组（SPN 190/512/513/897/899/1483/2432）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数+REAL
 * 接口约定 (Contract)   : 只解析前 7 字节；byte8 保留未用，输出不依赖它
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   byte1 低 4 位 = 启停模式(SPN 899)；高 4 位 = 扭矩/转速控制模式(SPN 897)
//   byte2 = 实际发动机扭矩百分比(SPN 513)，-125 % 偏移
//   byte3 = 驾驶员需求扭矩百分比(SPN 512)，-125 % 偏移
//   byte4..5 = 发动机转速(SPN 190)，0.125 rpm/bit，小端
//   byte6 = 控制装置源地址(SPN 1483)
//   byte7 = 发动机需求扭矩(SPN 2432)，1 %/bit，-125 % 偏移
// 计算口径 / formula:
//   rpm = (b4 + b5*256) * 0.125
//   扭矩 % = 原始值 - 125
// 调用示例 / usage:
//   bOk := FC_DL_J1939Eec1Parse(aByte := aEec1, rSpeedRpm => rRpm,
//           rTorqueActualPct => rTq, rTorqueDemandPct => rDem);
// 扫描周期 / 每收到一帧 EEC1（通常 10..100 ms 周期）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_J1939Eec1Parse : BOOL
VAR_INPUT
    aByte : ARRAY[1..8] OF INT;   // EEC1 数据场
END_VAR
VAR_OUTPUT
    rSpeedRpm        : REAL;   // 发动机转速 [rpm]
    rTorqueActualPct : REAL;   // 实际扭矩 [%]
    rTorqueDemandPct : REAL;   // 驾驶员需求扭矩 [%]
    rEngDemandPct    : REAL;   // 发动机需求扭矩 [%]
    nStarterMode     : INT;    // 启停模式 [0..15]
    nTorqueMode      : INT;    // 扭矩控制模式 [0..15]
    nCtrlSrcAddr     : INT;    // 控制装置源地址 [0..255]
    nRawSpeed        : INT;    // 转速原始值 [0..65535]
END_VAR
VAR
    i : INT;
END_VAR

// 段 1｜预置
rSpeedRpm := 0.0;
rTorqueActualPct := -125.0;
rTorqueDemandPct := -125.0;
rEngDemandPct := -125.0;
nStarterMode := 0;
nTorqueMode := 0;
nCtrlSrcAddr := 0;
nRawSpeed := 0;

// 段 2｜守卫
FOR i := 1 TO 8 DO
    IF (aByte[i] < 0) OR (aByte[i] > 255) THEN
        FC_DL_J1939Eec1Parse := FALSE;
        RETURN;
    END_IF;
END_FOR;

// 段 3｜模式位
nStarterMode := aByte[1] AND 15;
nTorqueMode := (aByte[1] / 16) MOD 16;

// 段 4｜转速（0.125 rpm/bit）
nRawSpeed := aByte[4] + aByte[5] * 256;
IF nRawSpeed = 65535 THEN
    rSpeedRpm := 0.0;                       // 0xFF 全 1 为"不可用"
ELSIF nRawSpeed = 65534 THEN
    rSpeedRpm := 0.0;                       // 0xFE 全 1 为"故障"
ELSE
    rSpeedRpm := INT_TO_REAL(nRawSpeed) * 0.125;
END_IF;

// 段 5｜扭矩（-125 % 偏移）
rTorqueActualPct := INT_TO_REAL(aByte[2]) - 125.0;
rTorqueDemandPct := INT_TO_REAL(aByte[3]) - 125.0;
rEngDemandPct := INT_TO_REAL(aByte[7]) - 125.0;

// 段 6｜控制源
nCtrlSrcAddr := aByte[6];
FC_DL_J1939Eec1Parse := TRUE;
END_FUNCTION
