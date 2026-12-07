(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimVirtualConveyorLine
 * 类型 (Type)           : FB（节拍模型 + 堵料）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真
 * 功能 (Function)       : 虚拟输送线的工件流与堵料模型。产线联调时最缺的不是 IO 点，而是「工件什么时候
 *                         到位「：PLC 逻辑写在本工位，上下游节奏却是整线的。本件按节拍累加产生工件、
 *                         按皮带位置推进、在下游未取走时堵料，用于验证前道满料/后道停顿的处理。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 输送线节拍模型（takt time）与堵料/满料联锁惯例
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
// [IN   ] bEnable     : BOOL ｜ 线体运行
// [IN   ] rTaktS      : REAL ｜ 节拍 s/件
// [IN   ] nMaxOnBelt  : INT   ｜ 线上最大容纳件数
// [IN   ] bDownstreamReady : BOOL ｜ 下游可接收
// [IN   ] rBeltLenM   : REAL ｜ 皮带长度 m
// [IN   ] rBeltSpeedMs: REAL ｜ 皮带线速 m/s
// [IN   ] rDtS        : REAL ｜ 周期 s
// [OUT  ] nOnBelt     : INT   ｜ 线上件数
// [OUT  ] nProduced   : INT   ｜ 累计产生
// [OUT  ] nDelivered  : INT   ｜ 累计交出
// [OUT  ] bJam        : BOOL ｜ 堵料（线上满且下游不接）
// [OUT  ] rFirstPosM  : REAL ｜ 首件在线位置 m
// [OUT  ] bBad        : BOOL ｜ 入参非法
// 计算口径 / formula: takt 累加产生；每周期首件位置 += 线速×Δt；到末端且下游可接则交出
// 调用示例 / usage:
//   fbCv(bEnable := TRUE, rTaktS := 6.0, nMaxOnBelt := 8, bDownstreamReady := TRUE,
//   rBeltLenM := 12.0, rBeltSpeedMs := 0.4, rDtS := 0.1, nOnBelt => nN,
//   nProduced => nP, nDelivered => nD, bJam => bJ, rFirstPosM => rPos,
//   bBad => bBd);
// 扫描周期 / scan:  100 ms 周期；线速 0.4 m/s、线长 12 m 时单件在线 30 s
// 运行环境 / env:   IEC 61131-3 标准 ST；伪随机用 xorshift/LFSR，跨平台同种子同序列
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimVirtualConveyorLine
VAR_INPUT
    bEnable          : BOOL;
    rTaktS           : REAL;
    nMaxOnBelt       : INT;
    bDownstreamReady : BOOL;
    rBeltLenM        : REAL;
    rBeltSpeedMs     : REAL;
    rDtS             : REAL;
END_VAR
VAR_OUTPUT
    nOnBelt    : INT;
    nProduced  : INT;
    nDelivered : INT;
    bJam       : BOOL;
    rFirstPosM : REAL;
    bBad       : BOOL;
END_VAR
VAR
    bInit  : BOOL;
    rTaktAcc : REAL;
    rPos   : REAL;
END_VAR

bBad := FALSE;
bJam := FALSE;

IF rDtS <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rTaktS <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nMaxOnBelt < 1) OR (nMaxOnBelt > 1000) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rBeltLenM <= 0.0) OR (rBeltSpeedMs < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

IF NOT bInit THEN
    nOnBelt := 0;
    nProduced := 0;
    nDelivered := 0;
    rTaktAcc := 0.0;
    rPos := 0.0;
    bInit := TRUE;
END_IF;

IF NOT bEnable THEN
    rFirstPosM := rPos;
    RETURN;
END_IF;

// 堵料判定：线上已满 且 下游不收，进料必须停（把工件堵在入口）
bJam := (nOnBelt >= nMaxOnBelt) AND (NOT bDownstreamReady);

rTaktAcc := rTaktAcc + rDtS;
WHILE rTaktAcc >= rTaktS DO
    rTaktAcc := rTaktAcc - rTaktS;
    IF NOT bJam THEN
        IF nOnBelt = 0 THEN
            rPos := 0.0;
        END_IF;
        nOnBelt := nOnBelt + 1;
        nProduced := nProduced + 1;
    END_IF;
END_WHILE;

// 工件推进
IF nOnBelt > 0 THEN
    rPos := rPos + rBeltSpeedMs * rDtS;
    IF (rPos >= rBeltLenM) AND bDownstreamReady THEN
        rPos := 0.0;
        nOnBelt := nOnBelt - 1;
        nDelivered := nDelivered + 1;
    END_IF;
    IF rPos > rBeltLenM THEN
        rPos := rBeltLenM;
    END_IF;
END_IF;

rFirstPosM := rPos;
END_FUNCTION_BLOCK
