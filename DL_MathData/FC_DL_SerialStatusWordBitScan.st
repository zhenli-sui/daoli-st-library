(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialStatusWordBitScan
 * 类型 (Type)           : FC（通信：状态字位扫描 · 首置位 / 置位计数 / 变化沿掩码）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       : 驱动器、阀岛、变频器的状态字通常是"一个 32 位字里塞十几个
 *                         布尔量"，现场最常见两个坑：① 只看某一个位，漏掉"同时有两个
 *                         状态位为真"的非法组合；② 靠轮询比对"上周期值"，但上周期值
 *                         是人手抄的另一个软元件，改一次逻辑就不同步。本件一次扫描
 *                         给出：最低置位位号（首出/首告警定位）、置位个数（多重置位判据）、
 *                         上升沿掩码与下降沿掩码（用 XOR 求变化，不需要保存两份历史）。
 *                         现场价值：把"状态字解析"变成三个可直接判据的输出，不再逐位 IF。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61131-3 位串运算与
 *                         CiA 402 状态字位定义惯例（bit0~bit3 状态、bit7 告警）独立
 *                         实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 位号 0 为最低位（LSB）。nFirstBit = −1 表示无置位。
 *                         变化沿掩码 = 本周期值 AND (本周期 XOR 上周期)，即"本周期为
 *                         1 且发生了跳变"；下降沿同理取上周期值。首次调用请把
 *                         dwPrev 初始化为与 dwNow 相同，否则全字都会被当成上升沿。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] dwNow      : DWORD ｜ 本周期状态字
// [IN   ] dwPrev     : DWORD ｜ 上周期状态字（由调用方保持）
// [OUT  ] nFirstBit  : INT   ｜ 最低置位位号 0~31，无置位为 −1
// [OUT  ] nCount     : INT   ｜ 置位个数 0~32
// [OUT  ] dwRiseMask : DWORD ｜ 上升沿位掩码
// [OUT  ] dwFallMask : DWORD ｜ 下降沿位掩码
// [OUT  ] dwChangeMask : DWORD ｜ 全部变化位（不分方向）
// [OUT  ] bMulti     : BOOL  ｜ 置位个数 > nMultiLimit（多重置位判据）
// [IN   ] nMultiLimit: INT   ｜ 允许的置位上限，建议 1（状态字通常互斥）
// [OUT  ] bValid     : BOOL  ｜ 扫描完成
// 调用示例 / usage: nRc := FC_DL_SerialStatusWordBitScan(dwNow := dwDriveStatus,
//     dwPrev := dwDriveStatusPrev, nFirstBit => nFB, nCount => nCnt,
//     dwRiseMask => dwRise, dwFallMask => dwFall, dwChangeMask => dwChg,
//     bMulti => bBad, nMultiLimit := 1, bValid => bOk);
//   IF bOk AND bBad THEN 报"状态字多重置位，疑通信错位" END_IF
//   IF bOk AND (SHR(dwRise, 7) MOD 2 = 1) THEN 触发告警上升沿处理 END_IF
//   处理完务必 dwDriveStatusPrev := dwDriveStatus;
// 扫描周期 / scan:   纯函数但隐含状态（dwPrev 由调用方保持）；随通信周期调用，
//                    建议 10~100ms，固定 32 次循环，耗时恒定
// 运行环境 / env:   IEC 61131-3 标准 ST；仅 DWORD 移位与 XOR/AND，
//                    CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_SerialStatusWordBitScan : INT
VAR_INPUT
    dwNow       : DWORD;
    dwPrev      : DWORD;
    nMultiLimit : INT;
END_VAR
VAR_OUTPUT
    nFirstBit    : INT;
    nCount       : INT;
    dwRiseMask   : DWORD;
    dwFallMask   : DWORD;
    dwChangeMask : DWORD;
    bMulti       : BOOL;
    bValid       : BOOL;
END_VAR
VAR
    i : INT;
    dwXor : DWORD;
END_VAR

FC_DL_SerialStatusWordBitScan := 0;
nFirstBit := -1;
nCount := 0;
dwRiseMask := 0;
dwFallMask := 0;
dwChangeMask := 0;
bMulti := FALSE;
bValid := FALSE;

(* 1) 变化掩码：XOR 一次得到所有跳变位，不必保存两份历史 *)
dwXor := dwNow XOR dwPrev;
dwChangeMask := dwXor;

(* 2) 上升沿 = 本周期为 1 且跳变；下降沿 = 上周期为 1 且跳变 *)
dwRiseMask := dwNow AND dwXor;
dwFallMask := dwPrev AND dwXor;

(* 3) 逐位扫描：首置位 + 置位计数。固定 32 次，与数据无关，耗时恒定 *)
FOR i := 0 TO 31 DO
    IF (SHR(dwNow, i) MOD 2) = 1 THEN
        IF nFirstBit < 0 THEN
            nFirstBit := i;
        END_IF
        nCount := nCount + 1;
    END_IF
END_FOR

(* 4) 多重置位判据：上限小于 1 时按 1 处理，避免误关判据 *)
IF nMultiLimit < 1 THEN
    bMulti := (nCount > 1);
ELSE
    bMulti := (nCount > nMultiLimit);
END_IF

bValid := TRUE;

END_FUNCTION
