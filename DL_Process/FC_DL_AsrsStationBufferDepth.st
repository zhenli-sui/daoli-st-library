(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AsrsStationBufferDepth
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·仓储物流（自动化立体库 AS/RS 设备层）
 * 功能 (Function)       :
 *   库前出入库站台缓冲位深度与阻塞判定：站台位被下游未取走时，
 *   堆垛机放货会"堵在门口"。本件按当前占用、下游清空速率与堆垛机到达间隔，
 *   算还能接收几件、什么时候必须叫停，并给出预计阻塞时刻。

 * 溯源 (Origin)         : 道莅自研 · 依据 GB/T 28576 站台缓冲与作业节拍约定、VDI 3641 物流设备吞吐匹配
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/INT/DINT/BOOL
 * 接口约定 (Contract)   : 缓冲位数、当前占用、到达间隔 s、清空间隔 s
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nBufferSlots : INT                  ｜ 站台缓冲位数
// [IN  ] nOccupied    : INT                  ｜ 当前占用
// [IN  ] rArriveSec   : REAL                 ｜ 堆垛机到达间隔 [s]
// [IN  ] rClearSec    : REAL                 ｜ 下游清空间隔 [s]
// [IN  ] nBatchSize   : INT                  ｜ 本批待放件数
// [OUT ] nFreeSlots   : INT                  ｜ 剩余空位
// [OUT ] nCanAccept   : INT                  ｜ 本批可接收件数
// [OUT ] rBlockInSec  : REAL                 ｜ 预计阻塞时间 [s]（-1 = 不阻塞）
// [OUT ] bBlockNow    : BOOL                 ｜ TRUE = 现在就满
// 计算口径 / formula:
//   空位 = nBufferSlots − nOccupied
//   净流入速率 = 1/rArrive − 1/rClear（件/s）；> 0 时 阻塞时刻 = 空位 / 净速率
//   可接收 = min(nBatchSize, 空位)
// 调用示例 / usage:
//   nA := FC_DL_AsrsStationBufferDepth(nBufferSlots := 8, nOccupied := 5, rArriveSec := 45.0,
//           rClearSec := 60.0, nBatchSize := 6,
//           nFreeSlots => nF, nCanAccept => nA, rBlockInSec => rT, bBlockNow => bB);
//     // 空位 3，净流入 0.0056 件/s → 约 540 s 后阻塞
// 扫描周期 / scan: 每 10 s 或每件放货前一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AsrsStationBufferDepth : REAL
VAR_INPUT
    nBufferSlots : INT;    // 缓冲位数
    nOccupied    : INT;    // 当前占用
    rArriveSec   : REAL;   // 到达间隔 [s]
    rClearSec    : REAL;   // 清空间隔 [s]
    nBatchSize   : INT;    // 本批件数
END_VAR
VAR_OUTPUT
    nFreeSlots   : INT;    // 空位
    nCanAccept   : INT;    // 可接收
    rBlockInSec  : REAL;   // 阻塞时刻 [s]
    bBlockNow    : BOOL;   // 已满
END_VAR
VAR CONSTANT
    DL_EPS : REAL := 0.0001;
    DL_NEG : REAL := -1.0;
END_VAR
VAR
    rNetRate : REAL;
END_VAR

nFreeSlots := 0;
nCanAccept := 0;
rBlockInSec := DL_NEG;
bBlockNow := FALSE;

// 段 1｜空位
nFreeSlots := nBufferSlots - nOccupied;
IF nFreeSlots <= 0 THEN
    nFreeSlots := 0;
    bBlockNow := TRUE;
END_IF;

// 段 2｜可接收
nCanAccept := nFreeSlots;
IF nBatchSize < nCanAccept THEN
    nCanAccept := nBatchSize;
END_IF;

// 段 3｜阻塞时刻（净流入为正才有意义）
IF rArriveSec > DL_EPS AND rClearSec > DL_EPS AND nFreeSlots > 0 THEN
    rNetRate := 1.0 / rArriveSec - 1.0 / rClearSec;
    IF rNetRate > DL_EPS THEN
        rBlockInSec := INT_TO_REAL(nFreeSlots) / rNetRate;
    END_IF;
END_IF;
FC_DL_AsrsStationBufferDepth := rNetRate;

END_FUNCTION
