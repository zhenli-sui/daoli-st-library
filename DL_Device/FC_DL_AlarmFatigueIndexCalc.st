(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmFatigueIndexCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·报警治理
 * 功能 (Function)       :
 *   操作员报警负荷疲劳指数（0~100）：
 *      每小时每人报警数 n=A/(h·操作员数)；疲劳指数 F=100·(1−e^(−n/20))·(1+中位确认时延/600)。
 *      指数形式而非线性：n 从 5 增到 10 的体感恶化远大于 55 增到 60，线性式会把两者等同。
 *      ISA-18.2 建议稳态 n≤6/h/人；F>60 视为超载，应做报警合理化而不是加人。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-18.2-2016 第 8/11/12 章、IEC 62682、EEMUA 191（报警系统绩效）、NAMUR NA 102、ISO 14224（维护数据口径）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 班次报警总数、班次时长 h、操作员人数、中位确认时延 s
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fAlarmCount      : REAL                       ｜ 班次报警总数
// [IN  ] fShiftHours      : REAL                       ｜ 班次时长 h
// [IN  ] nOperators       : INT                        ｜ 在岗操作员数
// [IN  ] fMedianAckS      : REAL                       ｜ 中位确认时延 s
// [OUT ] fPerHourPerOp    : REAL                       ｜ 每人每小时报警数
// [OUT ] fFatigueIndex    : REAL                       ｜ 疲劳指数 0~100
// [OUT ] bRateHigh        : BOOL                       ｜ 速率超载（>6/h）
// [OUT ] bOverloaded      : BOOL                       ｜ 综合超载（F>60）
// [LOC ] nAckMin          : REAL                       ｜ 中位确认时延 min
// 计算口径 / formula: n=A/(h·Nop)；F=100(1−e^(−n/20))(1+med/600)；n>6 或 F>60 判超载
// 调用示例 / usage:
//   bOk := FC_DL_AlarmFatigueIndexCalc(fAlarmCount := 240.0, fShiftHours := 8.0,
//           nOperators := 2, fMedianAckS := 12.0, fPerHourPerOp => fPh,
//           fFatigueIndex => fF);
//   // 期望输出: fPh=15.00 fF=53.82
// 扫描周期 / scan:  随报警事件或每班一次；纯函数，输入上一周期递推量，可放 500 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmFatigueIndexCalc : BOOL
VAR_INPUT
    fAlarmCount      : REAL                      ;  // 班次报警总数 / Alarm count in shift
    fShiftHours      : REAL                      ;  // 班次时长 h / Shift length
    nOperators       : INT                       ;  // 在岗操作员数 / Operator count
    fMedianAckS      : REAL                      ;  // 中位确认时延 s / Median ack delay
END_VAR
VAR_OUTPUT
    fPerHourPerOp    : REAL                      ;  // 每人每小时报警数 / Alarms per hour per operator
    fFatigueIndex    : REAL                      ;  // 疲劳指数 0~100 / Fatigue index
    bRateHigh        : BOOL                      ;  // 速率超载（>6/h） / Rate overload
    bOverloaded      : BOOL                      ;  // 综合超载（F>60） / Overloaded
END_VAR
VAR
    nAckMin          : REAL                      ;  // 中位确认时延 min / Median ack in minutes
END_VAR

IF (fShiftHours <= 0.0) OR (nOperators <= 0) THEN
    fPerHourPerOp := 0.0; fFatigueIndex := 0.0; bRateHigh := FALSE; bOverloaded := FALSE;
    FC_DL_AlarmFatigueIndexCalc := FALSE;
    RETURN;
END_IF;

fPerHourPerOp := fAlarmCount / fShiftHours / INT_TO_REAL(nOperators);

nAckMin := fMedianAckS / 60.0;
IF nAckMin < 0.0 THEN nAckMin := 0.0; END_IF;

fFatigueIndex := 100.0 * (1.0 - EXP(-fPerHourPerOp / 20.0)) * (1.0 + nAckMin / 10.0);
IF fFatigueIndex > 100.0 THEN fFatigueIndex := 100.0; END_IF;

bRateHigh := fPerHourPerOp > 6.0;
bOverloaded := fFatigueIndex > 60.0;

FC_DL_AlarmFatigueIndexCalc := bOverloaded = FALSE;

END_FUNCTION
