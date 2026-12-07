(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TabletRejectDelayCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药压片剔废时序
 * 功能 (Function)       :
 *   算“从检测工位到剔废工位”的剔废延时：按转台角位移与转速换算时间，
 *   叠加气阀响应补偿，并判定是否需要**多等一圈**。
 *   ① 角位移超过 360° 时必须进位整圈：延时算出来 0.8 s 而一圈只要 0.5 s，
 *      说明目标片已经转到下一圈，按 0.8 s 直接放行会剔掉后面的好片；
 *   ② 延时上限必须校验小于一圈时间，否则剔除与检测永远错位、且现场看不出来
 *      （废片被剔，但剔的是另一片，统计上“剔废率正常”而质量放行却在漏）；
 *   ③ 气阀响应（典型 8~15 ms）要在延时里**减掉**，不是加上：延时从检测沿开始计时，
 *      阀真正动作的时刻 = 计时到 + 阀响应，所以预置值要提前。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《药品生产质量管理规范》
 *                         （2010 修订）附录一第 9 章压片在线剔除要求；
 *                         旋转式压片机设备手册“检测—剔除工位角位移与阀响应补偿”章节；
 *                         GB/T 33890 高速压片机控制接口（剔除信号时序）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 输出延时已扣阀响应，可能为 0，调用方须按 0 处理（不舍入为负）
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rSpeedRpm   : 转台转速 r/min（典型 20..80）
//   nStations   : 冲模数（典型 30..61），仅用于算产能
//   rAngleDeg   : 检测工位到剔废工位的角位移（沿转向），0..720
//   rValveMs    : 剔废气阀从得电到出气的响应时间 ms
// 输出：
//   nTurns      : 需要等待的整圈数（0 或 1）
//   rDelayMs    : 预置延时 ms（已扣阀响应，最小 0）
//   rRatePcsMin : 理论产能 片/min = 转速×冲数
//   bFeasible   : 时序是否可实现（延时 < 一圈）
// 计算口径 / formula:
//   一圈时间 T360 = 60000/rpm (ms)；总角位移 = rAngleDeg
//   nTurns = TRUNC(rAngleDeg/360)；延时 = (rAngleDeg mod 360)/360×T360 − rValveMs
// 调用示例 / usage:
//   bOk := FC_DL_TabletRejectDelayCalc(rSpeedRpm := 45.0, nStations := 45,
//            rAngleDeg := 210.0, rValveMs := 10.0, nTurns => nT,
//            rDelayMs => rD, rRatePcsMin => rR, bFeasible => bF);
// 扫描周期 / 换批或改速时算一次；改速后必须重算（延时与转速成反比）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TabletRejectDelayCalc : BOOL
VAR_INPUT
    rSpeedRpm : REAL;
    nStations : INT;
    rAngleDeg : REAL;
    rValveMs  : REAL;
END_VAR
VAR_OUTPUT
    nTurns      : INT;
    rDelayMs    : REAL;
    rRatePcsMin : REAL;
    bFeasible   : BOOL;
    nErr        : INT;   // 0 正常 / 1 转速非法 / 2 冲数非法 / 3 角位移非法 / 4 阀响应非法
END_VAR
VAR
    rT360 : REAL;
    rRel  : REAL;
    rRest : REAL;
END_VAR

// 段 1｜预置
nTurns := 0;
rDelayMs := 0.0;
rRatePcsMin := 0.0;
bFeasible := FALSE;
nErr := 0;

// 段 2｜守卫
IF (rSpeedRpm <= 0.0) OR (rSpeedRpm > 300.0) THEN
    nErr := 1;
    FC_DL_TabletRejectDelayCalc := FALSE;
    RETURN;
END_IF;
IF (nStations < 1) OR (nStations > 120) THEN
    nErr := 2;
    FC_DL_TabletRejectDelayCalc := FALSE;
    RETURN;
END_IF;
IF (rAngleDeg < 0.0) OR (rAngleDeg > 720.0) THEN
    nErr := 3;
    FC_DL_TabletRejectDelayCalc := FALSE;
    RETURN;
END_IF;
IF (rValveMs < 0.0) OR (rValveMs > 200.0) THEN
    nErr := 4;
    FC_DL_TabletRejectDelayCalc := FALSE;
    RETURN;
END_IF;

// 段 3｜一圈时间
rT360 := 60000.0 / rSpeedRpm;

// 段 4｜整圈与圈内角位移
nTurns := TRUNC(rAngleDeg / 360.0);
rRest := rAngleDeg - nTurns * 360.0;
rRel := rRest / 360.0 * rT360;

// 段 5｜扣阀响应（提前量），下限 0
rDelayMs := rRel - rValveMs;
IF rDelayMs < 0.0 THEN
    rDelayMs := 0.0;
END_IF;
IF rDelayMs >= rT360 THEN
    rDelayMs := rT360;              // 理论不可达，钳位并置不可行
    bFeasible := FALSE;
ELSE
    bFeasible := TRUE;
END_IF;

// 段 6｜产能
rRatePcsMin := rSpeedRpm * nStations;
FC_DL_TabletRejectDelayCalc := TRUE;
END_FUNCTION
