(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AsrsEmptyPalletReturn
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·仓储物流（自动化立体库 AS/RS 设备层）
 * 功能 (Function)       :
 *   空托盘（空箱）回收平衡：出库作业会产生空托盘，入库作业需要空托盘，
 *   库前缓存区容量有限。本件按时段的出库量、入库量、回收延迟与缓存容量，
 *   算回收车需求趟数与缺口，避免"空托堆积堵站台"或"无托可发"。

 * 溯源 (Origin)         : 道莅自研 · 依据 GB/T 28576 托盘循环与站台缓冲约定、GB/T 2934 联运通用平托盘尺寸与作业要求
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/INT/DINT/BOOL
 * 接口约定 (Contract)   : 出库件数、入库件数、回收延迟 min、缓存位、单车装载数
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nOutbound   : INT                   ｜ 时段内出库件数（产生空托）
// [IN  ] nInbound    : INT                   ｜ 时段内入库件数（消耗空托）
// [IN  ] nBufferSlots: INT                   ｜ 空托缓存位数
// [IN  ] nPerTrip    : INT                   ｜ 回收车单趟装载数
// [IN  ] rDelayMin   : REAL                  ｜ 回收平均延迟 [min]
// [IN  ] rPeriodMin  : REAL                  ｜ 统计时长 [min]
// [OUT ] nNetEmpty   : INT                   ｜ 净空托增量（正=积压）
// [OUT ] nTripsNeed  : INT                   ｜ 需回收趟数
// [OUT ] bBufferRisk : BOOL                  ｜ TRUE = 缓存将溢出
// 计算口径 / formula:
//   净增量 = nOutbound − nInbound
//   需趟数 = ceil(max(净增量,0) / nPerTrip) × (rPeriodMin / rDelayMin 的取整折算)
//   溢出风险：净增量 + 延迟在途量 > nBufferSlots
// 调用示例 / usage:
//   nT := FC_DL_AsrsEmptyPalletReturn(nOutbound := 120, nInbound := 80, nBufferSlots := 30,
//           nPerTrip := 12, rDelayMin := 15.0, rPeriodMin := 60.0,
//           nNetEmpty => nNet, nTripsNeed => nTrip, bBufferRisk => bRisk);
//     // 净积压 40，缓存 30 → 溢出风险
// 扫描周期 / scan: 每 5 min 或每批次结束一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AsrsEmptyPalletReturn : REAL
VAR_INPUT
    nOutbound    : INT;    // 出库件数
    nInbound     : INT;    // 入库件数
    nBufferSlots : INT;    // 缓存位
    nPerTrip     : INT;    // 单车装载
    rDelayMin    : REAL;   // 回收延迟 [min]
    rPeriodMin   : REAL;   // 统计时长 [min]
END_VAR
VAR_OUTPUT
    nNetEmpty    : INT;    // 净增量
    nTripsNeed   : INT;    // 需趟数
    bBufferRisk  : BOOL;   // 溢出风险
END_VAR
VAR CONSTANT
    DL_MINRATE : REAL := 1.0;
END_VAR
VAR
    rInFlight : REAL;
    rPending  : REAL;
    nQuad     : INT;
END_VAR

nNetEmpty := 0;
nTripsNeed := 0;
bBufferRisk := FALSE;

// 段 1｜净增量
nNetEmpty := nOutbound - nInbound;

// 段 2｜在途量（延迟期间产生的空托同时在路上）
IF rDelayMin > DL_MINRATE AND rPeriodMin > DL_MINRATE THEN
    rInFlight := INT_TO_REAL(nNetEmpty) * rDelayMin / rPeriodMin;
    IF rInFlight < 0.0 THEN
        rInFlight := 0.0;
    END_IF;
END_IF;
rPending := INT_TO_REAL(nNetEmpty) + rInFlight;

// 段 3｜趟数（向上取整，用加半再截断代替 CEIL 的整数化）
IF nPerTrip > 0 AND rPending > 0.0 THEN
    nQuad := REAL_TO_INT(rPending / INT_TO_REAL(nPerTrip) * 1.0 + 0.999);
    nTripsNeed := nQuad;
END_IF;

// 段 4｜溢出风险
IF rPending > INT_TO_REAL(nBufferSlots) THEN
    bBufferRisk := TRUE;
END_IF;
FC_DL_AsrsEmptyPalletReturn := rPending;

END_FUNCTION
