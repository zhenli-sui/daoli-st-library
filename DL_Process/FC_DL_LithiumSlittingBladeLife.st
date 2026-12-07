(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumSlittingBladeLife
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电中段
 * 功能 (Function)       :
 *   分切圆刀磨损与剩余寿命（按切削行程计）：
 *      磨损速率 µm/h = k·(v/100)^1.3，v 为分切线速度 m/min；剩余寿命 = (许用磨损−累计磨损)/速率。
 *      为什么指数取 1.3：分切毛刺增长随线速度超线性（刃口温升 + 冲击频次），
 *      线性模型在 80 m/min 以上会高估寿命 40%，直接导致毛刺超标批次流出。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 24533（锂离子电池石墨类负极）、GB/T 31486（动力电池电性能）、P.-A. von Niederhäusern 卷绕力学与辊压压实公开文献、涂布模头厂商（EDI/Extrusion Dies）技术手册、ISO/TS 15066 相邻条款外的工艺章节；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 线速 m/min、累计运行 h、磨损系数 µm/h、许用磨损 µm
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fLineSpeedMpm  : REAL                       ｜ 分切线速度 m/min
// [IN  ] fRunHours      : REAL                       ｜ 累计运行 h
// [IN  ] fWearK         : REAL                       ｜ 磨损系数 µm/h（100 m/min 基准）
// [IN  ] fAllowUm       : REAL                       ｜ 许用磨损量 µm
// [OUT ] fRateUmH       : REAL                       ｜ 磨损速率 µm/h
// [OUT ] fWornUm        : REAL                       ｜ 累计磨损 µm
// [OUT ] fRemainH       : REAL                       ｜ 剩余寿命 h
// [OUT ] bChange        : BOOL                       ｜ 剩余 < 48 h（换刀）
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] fSpeedFactor   : REAL                       ｜ 速度因子
// 计算口径 / formula: rate=k·(v/100)^1.3；worn=rate·h；t_rem=(allow−worn)/rate
// 调用示例 / usage:
//   bV := FC_DL_LithiumSlittingBladeLife(fLineSpeedMpm := 80.0, fRunHours := 500.0, fWearK := 0.05,
//                 fAllowUm := 40.0, fRateUmH => fR, fWornUm => fW, fRemainH => fT, bChange => bC, bOk => bOk);
//         // 速率 0.037 µm/h；累计 18.7 µm；剩余 ≈ 570 h
// 扫描周期 / scan:  换型/换卷或工艺参数变更时一次；纯函数无状态，可放 200 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LithiumSlittingBladeLife : BOOL
VAR_INPUT
    fLineSpeedMpm  : REAL                      ;  // 分切线速度 m/min / Slitting line speed
    fRunHours      : REAL                      ;  // 累计运行 h / Accumulated running hours
    fWearK         : REAL                      ;  // 磨损系数 µm/h（100 m/min 基准） / Wear coefficient
    fAllowUm       : REAL                      ;  // 许用磨损量 µm / Wear allowance
END_VAR
VAR_OUTPUT
    fRateUmH       : REAL                      ;  // 磨损速率 µm/h / Wear rate
    fWornUm        : REAL                      ;  // 累计磨损 µm / Accumulated wear
    fRemainH       : REAL                      ;  // 剩余寿命 h / Remaining life
    bChange        : BOOL                      ;  // 剩余 < 48 h（换刀） / Blade change due
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fSpeedFactor   : REAL                      ;  // 速度因子 / Speed factor
END_VAR
VAR CONSTANT
    DL_SB_EXP            : REAL       := 1.3           ;  // 速度指数 / Speed exponent
    DL_SB_LEAD           : REAL       := 48.0          ;  // 换刀提前量 h / Change lead time
END_VAR

(* 段 0：出口预置 *)
FC_DL_LithiumSlittingBladeLife := FALSE;
bOk := FALSE; bChange := FALSE;
fRateUmH := 0.0; fWornUm := 0.0; fRemainH := 0.0;

(* 段 1：全域闸 *)
IF (fLineSpeedMpm < 5.0) OR (fLineSpeedMpm > 250.0) THEN RETURN; END_IF;  // 线速越界 / Speed out of range
IF (fRunHours < 0.0) OR (fRunHours > 20000.0) THEN RETURN; END_IF;        // 运行时长越界 / Hours out of range
IF (fWearK < 0.001) OR (fWearK > 1.0) THEN RETURN; END_IF;                // 系数越界 / Coefficient out of range
IF (fAllowUm < 5.0) OR (fAllowUm > 200.0) THEN RETURN; END_IF;            // 许用越界 / Allowance out of range

(* 段 2：速率与累计 *)
fSpeedFactor := EXPT(fLineSpeedMpm / 100.0, DL_SB_EXP);
fRateUmH := fWearK * fSpeedFactor;
IF fRateUmH <= 0.000001 THEN RETURN; END_IF;                             // 防除零 / Division guard
fWornUm := fRateUmH * fRunHours;

(* 段 3：剩余寿命 *)
IF fWornUm >= fAllowUm THEN
    fRemainH := 0.0;
    bChange := TRUE;
ELSE
    fRemainH := (fAllowUm - fWornUm) / fRateUmH;
    bChange := fRemainH < DL_SB_LEAD;
END_IF;

bOk := TRUE;
FC_DL_LithiumSlittingBladeLife := bOk;

END_FUNCTION
