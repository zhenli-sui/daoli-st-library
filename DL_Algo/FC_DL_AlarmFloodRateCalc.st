(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmFloodRateCalc
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   报警泛滥率计算与判定。
 *   按窗口内报警条数、窗口时长与同时在线运行员数折算到每运行员每小时，
 *   与 ISA 18.2 的泛滥阈值比较，输出是否处于泛滥状态。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA 18.2 报警系统绩效指标（每运行员 10 分钟报警数 > 10 判泛滥）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 报警数 0..100000；窗口 1..1440 min；运行员 1..50
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] nAlarmCount       : INT ｜ 窗口内报警条数
// [IN] nWindowMin        : INT ｜ 统计窗口 min
// [IN] nOperatorCnt      : INT ｜ 在线运行员数
// [IN] rFloodThresh      : REAL ｜ 泛滥阈值 条/10min/人
// [OUT] rRatePerHour      : REAL ｜ 每运行员每小时报警数
// [OUT] rRatePer10Min     : REAL ｜ 每运行员每 10 分钟报警数
// [OUT] bFlood            : BOOL ｜ 处于泛滥
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: r10=count/(win/10)/ops；rH=r10*6；r10>thresh → 泛滥
// 调用示例 / usage:
//   bOk := FC_DL_AlarmFloodRateCalc(180, 60, 2, 10.0, rH, r10, bFlood);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmFloodRateCalc : BOOL
VAR_INPUT
        nAlarmCount  : INT  ;  // 报警条数
        nWindowMin   : INT  ;  // 窗口 min
        nOperatorCnt : INT  ;  // 运行员数
        rFloodThresh : REAL ;  // 泛滥阈值

END_VAR
VAR_OUTPUT
        rRatePerHour  : REAL ;  // 每人每小时
        rRatePer10Min : REAL ;  // 每人每10分钟
        bFlood        : BOOL ;  // 泛滥
        bOk           : BOOL ;  // 参数合法

END_VAR
VAR
        rWindows : REAL ;  // 窗口内 10 分钟段数
        rHeads   : REAL ;  // 运行员数折实
END_VAR
        rRatePerHour := 0.0;
        rRatePer10Min := 0.0;
        bFlood := FALSE;
        bOk := FALSE;
        IF (nAlarmCount < 0) OR (nWindowMin <= 0) THEN
            RETURN;
        END_IF;
        IF (nOperatorCnt <= 0) OR (rFloodThresh <= 0.0) THEN
            RETURN;
        END_IF;
        rWindows := INT_TO_REAL(nWindowMin) / 10.0;
        rHeads := INT_TO_REAL(nOperatorCnt);
        (* 先折算到每运行员每 10 分钟，再乘 6 得每小时 *)
        rRatePer10Min := INT_TO_REAL(nAlarmCount) / rWindows / rHeads;
        rRatePerHour := rRatePer10Min * 6.0;
        bFlood := rRatePer10Min > rFloodThresh;
        bOk := TRUE;
        FC_DL_AlarmFloodRateCalc := bOk;
END_FUNCTION
