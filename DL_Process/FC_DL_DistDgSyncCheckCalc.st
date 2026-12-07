(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistDgSyncCheckCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电与变电所（柴发/发电机同期）
 * 功能 (Function)       :
 *   柴发或分布式电源并入低压母线的同期合闸条件校核：压差、频差、相角差三条同时满足才放行。
 *   同期不是「电压差不多就行」：相角差 10 度在 0.4 kV 上就是 70 V 的合闸冲击，
 *   足以让柴发跳机或让并网点断路器跳闸。本件把三条偏差都量化，并给出「还差哪一个」的
 *   阻塞原因编号，便于励磁/调速回路针对性调整。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 2820.5 往复式内燃机驱动的
 *                         发电机组（并联运行与同期条件）、GB/T 19964 光伏发电站接入
 *                         电力系统技术规定与 GB/T 36547 电化学储能系统接入（电压/频率/
 *                         相角偏差与合闸窗口）、IEEE 1547 互联标准；判据自实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
 *                         相角差用「相位差折返」实现，不依赖任何同期继电器库
 * 接口约定 (Contract)   : 电压单位 V、频率单位 Hz、相角单位 deg（0~360，可不等基准）；
 *                         合闸窗口按「相角差持续进入窗口」判定，本件只做单点判定，
 *                         滑差闭锁与窗口持续判定由调用方用扫描周期计数实现；
 *                         返回值为相角差绝对值，便于上位机显示
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   dU  = (Vdg - Vgrid)/Vgrid * 100        压差 [%]
//   dF  = Fdg - Fgrid                      频差 [Hz]
//   dPh = wrap(Phdg - Phgrid) 到 -180..180  相角差 [deg]
//   判据：|dU| <= Ulim 且 |dF| <= Flim 且 |dPh| <= Phlim → bSyncOk
//   阻塞原因优先级：1 压差 ＞ 2 频差 ＞ 3 相角（先稳电压再调速再等相角）
// 调用示例 / usage:
//   bOk := FC_DL_DistDgSyncCheckCalc(rGridV := 400.0, rGridHz := 50.00,
//           rDgV := 404.0, rDgHz := 50.08, rDgPhaseDeg := 352.0, rGridPhaseDeg := 0.0,
//           rULimPct := 5.0, rFLimHz := 0.20, rPhLimDeg := 10.0,
//           rVDiffPct => rDU, rFDiffHz => rDF, rPhDiffDeg => rDP,
//           bSyncOk => bOk, nBlockReason => nWhy);
// 扫描周期 / 10 ms（同期合闸要求相角窗口判断足够细，否则窗口被跨过）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DistDgSyncCheckCalc : BOOL
VAR_INPUT
    rGridV        : REAL;  // 母线电压 [V]
    rGridHz       : REAL;  // 母线频率 [Hz]
    rGridPhaseDeg : REAL;  // 母线相位 [deg]
    rDgV          : REAL;  // 发电侧电压 [V]
    rDgHz         : REAL;  // 发电侧频率 [Hz]
    rDgPhaseDeg   : REAL;  // 发电侧相位 [deg]
    rULimPct      : REAL;  // 压差限 [%]，柴发并网常取 5
    rFLimHz       : REAL;  // 频差限 [Hz]，常取 0.2
    rPhLimDeg     : REAL;  // 相角差限 [deg]，常取 10
END_VAR
VAR_OUTPUT
    rVDiffPct   : REAL;  // 压差 [%]
    rFDiffHz    : REAL;  // 频差 [Hz]
    rPhDiffDeg  : REAL;  // 相角差绝对值 [deg]
    bSyncOk     : BOOL;  // TRUE = 三条同时满足，可发合闸令
    nBlockReason: INT;   // 0 无 ｜ 1 压差 ｜ 2 频差 ｜ 3 相角
END_VAR
VAR
    rD    : REAL;
END_VAR
VAR CONSTANT
    DL_100 : REAL := 100.0;
    DL_180 : REAL := 180.0;
    DL_360 : REAL := 360.0;
    DL_EPS : REAL := 0.0001;
END_VAR

// 段 1｜预置
rVDiffPct := 0.0;
rFDiffHz := 0.0;
rPhDiffDeg := 0.0;
bSyncOk := FALSE;
nBlockReason := 0;

IF (rGridV > DL_EPS) THEN
    // 段 2｜压差
    rVDiffPct := (rDgV - rGridV) / rGridV * DL_100;
    // 段 3｜频差
    rFDiffHz := rDgHz - rGridHz;
    // 段 4｜相角差折返到 -180..180 后取绝对值
    rD := rDgPhaseDeg - rGridPhaseDeg;
    IF rD > DL_180 THEN
        rD := rD - DL_360;
    ELSIF rD < -DL_180 THEN
        rD := rD + DL_360;
    END_IF;
    rPhDiffDeg := ABS(rD);

    // 段 5｜三条件判（按阻塞优先级给原因）
    IF ABS(rVDiffPct) > rULimPct THEN
        nBlockReason := 1;
    ELSIF ABS(rFDiffHz) > rFLimHz THEN
        nBlockReason := 2;
    ELSIF rPhDiffDeg > rPhLimDeg THEN
        nBlockReason := 3;
    ELSE
        nBlockReason := 0;
    END_IF;
    bSyncOk := nBlockReason = 0;
END_IF;

FC_DL_DistDgSyncCheckCalc := bSyncOk;
END_FUNCTION
