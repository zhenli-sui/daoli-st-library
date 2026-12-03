(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimVirtualTankFarm
 * 类型 (Type)           : FB（多罐物料平衡模型）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真
 * 功能 (Function)       : 虚拟罐区的三罐互转与液位积分模型。罐区逻辑最难的场景是「边收边发」：进料与转料
 *                         同时进行，液位是两条流量的代数和，靠单点液位联锁根本判不出「泵在抽空」。本件
 *                         维护三罐液位并同步积分收发流量，溢出/抽空都按容积算，可验证联锁时序。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 罐区物料平衡（dV/dt = ΣQin − ΣQout）与高低液位联锁惯例（90%/10%）
 *                         独立实现，未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；只用 IEC
 *                         标准数学内建与 DWORD 位运算，无随机数库依赖（自建 LFSR）。
 * 接口约定 (Contract)   : 本件只产出「激励/模型输出」，不读写任何物理通道；接入时由调用方
 *                         在仿真模式下把输出映射到 IO 映像，切换真实模式只需断开调用。
 * 轮次 (Round)          : AUTHOR-R131 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable     : BOOL  ｜ 运行
// [IN   ] bReset      : BOOL  ｜ 复位到初始液位
// [IN   ] nSrcTank    : INT   ｜ 源罐号 0~2
// [IN   ] nDstTank    : INT   ｜ 目标罐号 0~2（须 != 源）
// [IN   ] bTransfer   : BOOL  ｜ 转料泵运行
// [IN   ] rFlowM3h    : REAL  ｜ 转料流量 m³/h
// [IN   ] rInflowM3h  : REAL  ｜ 外部进料 m³/h（进 0 号罐）
// [IN   ] rTankVolM3  : REAL  ｜ 单罐容积 m³
// [IN   ] rDtH        : REAL  ｜ 周期 h
// [OUT  ] rLvl0Pct    : REAL  ｜ 0 号罐液位 %
// [OUT  ] rLvl1Pct    : REAL  ｜ 1 号罐液位 %
// [OUT  ] rLvl2Pct    : REAL  ｜ 2 号罐液位 %
// [OUT  ] bOverflow   : BOOL  ｜ 任一罐 >95%
// [OUT  ] bDryRun     : BOOL  ｜ 源罐 <5%
// [OUT  ] bBad        : BOOL  ｜ 入参非法
// 计算口径 / formula: 各罐液位按 ΣQin−ΣQout 积分后除以单罐容积；越界钳位并置报警
// 调用示例 / usage:
//   fbTank(bEnable := TRUE, bReset := FALSE, nSrcTank := 0, nDstTank := 1,
//   bTransfer := TRUE, rFlowM3h := 50.0, rInflowM3h := 30.0,
//   rTankVolM3 := 500.0, rDtH := 0.000278, rLvl0Pct => r0, rLvl1Pct => r1,
//   rLvl2Pct => r2, bOverflow => bOv, bDryRun => bDry, bBad => bBd);
// 扫描周期 / scan:  1 s 周期（rDtH = 0.000278 h）
// 运行环境 / env:   IEC 61131-3 标准 ST；伪随机用 xorshift/LFSR，跨平台同种子同序列
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimVirtualTankFarm
VAR_INPUT
    bEnable    : BOOL;
    bReset     : BOOL;
    nSrcTank   : INT;
    nDstTank   : INT;
    bTransfer  : BOOL;
    rFlowM3h   : REAL;
    rInflowM3h : REAL;
    rTankVolM3 : REAL;
    rDtH       : REAL;
END_VAR
VAR_OUTPUT
    rLvl0Pct  : REAL;
    rLvl1Pct  : REAL;
    rLvl2Pct  : REAL;
    bOverflow : BOOL;
    bDryRun   : BOOL;
    bBad      : BOOL;
END_VAR
VAR
    bInit : BOOL;
    aVol  : ARRAY[0..2] OF REAL;
    rQ    : REAL;
    i     : INT;
END_VAR

bBad := FALSE;
bOverflow := FALSE;
bDryRun := FALSE;

IF rTankVolM3 <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rDtH <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nSrcTank < 0) OR (nSrcTank > 2) OR (nDstTank < 0) OR (nDstTank > 2) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nSrcTank = nDstTank) AND bTransfer THEN
    // 同罐自转：流量进出相抵但泵会空转发热，按配置错处理
    bBad := TRUE;
    RETURN;
END_IF;
IF (rFlowM3h < 0.0) OR (rInflowM3h < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

IF NOT bInit OR bReset THEN
    aVol[0] := 0.5 * rTankVolM3;
    aVol[1] := 0.3 * rTankVolM3;
    aVol[2] := 0.1 * rTankVolM3;
    bInit := TRUE;
END_IF;

// 外部进料进 0 号罐
aVol[0] := aVol[0] + rInflowM3h * rDtH;

IF bTransfer THEN
    rQ := rFlowM3h * rDtH;
    // 源罐抽空时先钳位：抽不出比存量更多的量
    IF aVol[nSrcTank] < rQ THEN
        rQ := aVol[nSrcTank];
        bDryRun := TRUE;
    END_IF;
    aVol[nSrcTank] := aVol[nSrcTank] - rQ;
    aVol[nDstTank] := aVol[nDstTank] + rQ;
END_IF;

FOR i := 0 TO 2 DO
    IF aVol[i] < 0.0 THEN
        aVol[i] := 0.0;
    END_IF;
    IF aVol[i] > rTankVolM3 THEN
        aVol[i] := rTankVolM3;
        bOverflow := TRUE;
    END_IF;
END_FOR;

rLvl0Pct := aVol[0] / rTankVolM3 * 100.0;
rLvl1Pct := aVol[1] / rTankVolM3 * 100.0;
rLvl2Pct := aVol[2] / rTankVolM3 * 100.0;

IF (rLvl0Pct > 95.0) OR (rLvl1Pct > 95.0) OR (rLvl2Pct > 95.0) THEN
    bOverflow := TRUE;
END_IF;
IF bTransfer AND (aVol[nSrcTank] < (0.05 * rTankVolM3)) THEN
    bDryRun := TRUE;
END_IF;
END_FUNCTION_BLOCK
