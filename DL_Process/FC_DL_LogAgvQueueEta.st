(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LogAgvQueueEta
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·物流仓储·AGV 调度
 * 功能 (Function)       :
 *   AGV 任务队列的预计完成时间：任务数 × 单任务周期 / 可用车数 / 可用率。
 *   为什么除以可用率：车队名义 10 台，实际因充电、避让、故障只有 80 % 可用，
 *   不除就会把 ETA 报短 25 %，这是调度员最常被误导的地方。
 *   单任务周期含取货、行走、放货、返程，由上层按路线实测后传入，本件不做路径规划。
 *   ETA 超 60 min 置 bLate，供上游决定是否加派人工或拆单。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 6543（瓦楞纸箱）、GB/T 4857 系列（运输包装件试验）、McKee 公式（纸箱抗压 BCT）、FEFCO 包装设计准则、GB/T 18354（物流术语）、GB 50072（冷库设计）、VDI 4472 / FEM 9.851（仓储与堆垛计算）、ISA-95 第 2 层（物流作业）；VDI 4472、FEM 9.851、ISA-95 第 2 层调度
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 车队数与周期>0；可用率 0.3..1.0；ETA 单位分钟
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nTasks        : INT                      ｜ 待执行任务数
// [IN  ] fCycleMin     : REAL                     ｜ 单任务平均周期 min（0.5..120）
// [IN  ] nFleet        : INT                      ｜ 车队台数（1..200）
// [IN  ] fAvailPct     : REAL                     ｜ 可用率 %（30..100）
// [OUT ] fEtaMin       : REAL                     ｜ 队列清空预计分钟
// [OUT ] bLate         : BOOL                     ｜ ETA 超 60 min
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: eta = tasks×cycle / (fleet×avail/100)
// 调用示例 / usage:
//   bOk := FC_DL_LogAgvQueueEta(nTasks := 40, fCycleMin := 6.0, nFleet := 10, fAvailPct := 80.0,
//            fEtaMin => fE, bLate => bL, bOk => bV);
//   // 40×6/(10×0.8) = 30 min；若可用率降到 50 % 则 48 min，仍可接受
// 扫描周期 / scan:  每次任务入队或每 30 s 重算；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LogAgvQueueEta : BOOL
VAR_INPUT
    nTasks         : INT;
    fCycleMin      : REAL;
    nFleet         : INT;
    fAvailPct      : REAL;
END_VAR
VAR_OUTPUT
    fEtaMin        : REAL;
    bLate          : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    fCap           : REAL;
END_VAR
bOk := FALSE; fEtaMin := 0.0; bLate := FALSE;
IF (nTasks < 0) OR (fCycleMin <= 0.0) OR (fCycleMin > 120.0) THEN
    FC_DL_LogAgvQueueEta := FALSE;
    RETURN;
END_IF;
IF (nFleet < 1) OR (nFleet > 200) OR (fAvailPct < 30.0) OR (fAvailPct > 100.0) THEN
    FC_DL_LogAgvQueueEta := FALSE;
    RETURN;
END_IF;

fCap := INT_TO_REAL(nFleet) * fAvailPct / 100.0;
IF fCap <= 0.0 THEN
    FC_DL_LogAgvQueueEta := FALSE;
    RETURN;
END_IF;

fEtaMin := INT_TO_REAL(nTasks) * fCycleMin / fCap;
bLate := (fEtaMin > 60.0);
bOk := TRUE;
FC_DL_LogAgvQueueEta := bOk;
END_FUNCTION
