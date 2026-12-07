(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PortTruckSlotQuota
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口与散货码头
 * 功能 (Function)       :
 *   闸口集卡预约配额（每时段可放行预约数）与超配判定。
 *     配额 = 闸口数 × 3600 / 单车内务时长 × (1 − 爽约率)。
 *     为什么要扣爽约率：预约制下 10~20% 的车不来，不扣就会把配额放得太少、
 *     堆场闲时闸口空转；扣多了又会排长队。本件同时给出闸口利用率，
 *     利用率 >100% 说明配额超发，<70% 说明配额偏保守。
 *     本件只算稳态配额，不含潮汐式集中到港的排队仿真。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 18435（港口装卸术语）、JTS 165（海港总体设计规范）装卸能力与泊位通过能力章节、GB 16994（油码头安全）富余水深惯例、PIANC WG 报告（岸电与港口排放）；公式形式在件内注释给出
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 服务时长 s（60..900）；爽约率 %；输出辆/h
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nGates         : INT                    ｜ 闸口数
// [IN  ] fServiceSec    : REAL                   ｜ 单车闸口内务时长 s
// [IN  ] fNoShowPct     : REAL                   ｜ 预约爽约率 %
// [IN  ] nCapPerHour    : INT                    ｜ 闸口设计通过能力 辆/h
// [OUT ] fQuotaHour     : REAL                   ｜ 建议每小时配额 辆
// [OUT ] fUtilPct       : REAL                   ｜ 配额对设计能力利用率 %
// [OUT ] bOver          : BOOL                   ｜ 利用率超 105%（超发）
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// 计算口径 / formula: quota = gates×3600/service×(1−noshow) ；util = quota/cap×100
// 调用示例 / usage:
//   bV := FC_DL_PortTruckSlotQuota(nGates := 6, fServiceSec := 240.0, fNoShowPct := 12.0,
//             nCapPerHour := 80,
//             fQuotaHour => fQ, fUtilPct => fU, bOver => bO, bOk => bOk);
//     // 6×3600/240×0.88 = 79.2 辆/h；对设计 80 辆/h 利用率 99%，不超发
// 扫描周期 / scan:  每班次开闸前生成一次配额表；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PortTruckSlotQuota : BOOL
VAR_INPUT
    nGates         : INT                   ;  // 闸口数 / Number of gate lanes
    fServiceSec    : REAL                  ;  // 单车闸口内务时长 s / Service time per truck
    fNoShowPct     : REAL                  ;  // 预约爽约率 % / No-show rate in percent
    nCapPerHour    : INT                   ;  // 闸口设计通过能力 辆/h / Design gate capacity in trucks per hour
END_VAR
VAR_OUTPUT
    fQuotaHour     : REAL                  ;  // 建议每小时配额 辆 / Recommended quota per hour
    fUtilPct       : REAL                  ;  // 配额对设计能力利用率 % / Quota utilisation against design capacity
    bOver          : BOOL                  ;  // 利用率超 105%（超发） / Utilisation above 105 percent
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR CONSTANT
    DL_SEC_HOUR          : REAL       := 3600.0        ;  // 秒每小时 / Seconds per hour
    DL_OVER_LIM          : REAL       := 105.0         ;  // 超发门限 % / Oversubscription threshold
END_VAR

(* 段 0：出口预置 *)
FC_DL_PortTruckSlotQuota := FALSE;
bOk := FALSE; bOver := FALSE;
fQuotaHour := 0.0; fUtilPct := 0.0;

(* 段 1：全域闸 *)
IF (nGates < 1) OR (nGates > 40) THEN RETURN; END_IF;                  // 闸口数越界 / Gate count out of range
IF (fServiceSec < 60.0) OR (fServiceSec > 900.0) THEN RETURN; END_IF;  // 服务时长越界 / Service time out of range
IF (fNoShowPct < 0.0) OR (fNoShowPct > 40.0) THEN RETURN; END_IF;      // 爽约率越界 / No-show out of range
IF (nCapPerHour < 1) OR (nCapPerHour > 500) THEN RETURN; END_IF;       // 设计能力越界 / Capacity out of range

(* 段 2：计算 *)
fQuotaHour := INT_TO_REAL(nGates) * DL_SEC_HOUR / fServiceSec * (1.0 - fNoShowPct / 100.0);
fUtilPct := fQuotaHour / INT_TO_REAL(nCapPerHour) * 100.0;             // 利用率 / Utilisation
bOver := fUtilPct > DL_OVER_LIM;                                       // 超发判定 / Oversubscription
bOk := TRUE;
FC_DL_PortTruckSlotQuota := bOk;

END_FUNCTION
