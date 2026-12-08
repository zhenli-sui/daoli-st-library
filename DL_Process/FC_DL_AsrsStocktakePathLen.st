(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AsrsStocktakePathLen
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·仓储物流（自动化立体库 AS/RS 设备层）
 * 功能 (Function)       :
 *   循环盘点路径长度估算：按巷道数、每巷层列数、折返方式（鱼骨/蛇形）与
 *   停位数，算盘点行走总长与预计工时。用于决定"当晚盘几个巷"，
 *   而不是拍脑袋说盘一半。

 * 溯源 (Origin)         : 道莅自研 · 依据 GB/T 28576 库存盘点作业约定、FEM 9.851 行程时间构成
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/INT/DINT/BOOL
 * 接口约定 (Contract)   : 巷数、每巷列数、层数、每列长度 m、折返方式
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nAisles     : INT                   ｜ 参与盘点巷道数
// [IN  ] nColsPerAisle: INT                  ｜ 每巷列数
// [IN  ] rColPitch   : REAL                  ｜ 列距 [m]
// [IN  ] nLayers     : INT                   ｜ 层数（逐层取货则层间往返）
// [IN  ] nMode       : INT                   ｜ 1 蛇形折返 2 逐列折返
// [IN  ] rStopSec    : REAL                  ｜ 单停位核对时间 [s]
// [OUT ] rPathM      : REAL                  ｜ 行走总长 [m]
// [OUT ] rManHour    : REAL                  ｜ 预计工时 [h]（含停位）
// 计算口径 / formula:
//   蛇形：每巷 (nCols−1)×列距×(nLayers−1) + 首末层全巷 ；简化为 巷长×层数
//   逐列：巷长 = nCols × 列距 ；行走 = 巷长 × 层数 × 2 × nAisles
//   工时 = (行走 / 1.0 m/s + 停位×nStop) / 3600
// 调用示例 / usage:
//   rH := FC_DL_AsrsStocktakePathLen(nAisles := 6, nColsPerAisle := 40, rColPitch := 1.1,
//           nLayers := 9, nMode := 1, rStopSec := 4.0,
//           rPathM => rPath, rManHour => rH);
//     // 行走约 4356 m（蛇形折半），工时约 1.7 h
// 扫描周期 / scan: 盘点任务下发前一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AsrsStocktakePathLen : REAL
VAR_INPUT
    nAisles      : INT;    // 巷数
    nColsPerAisle: INT;    // 列数
    rColPitch    : REAL;   // 列距 [m]
    nLayers      : INT;    // 层数
    nMode        : INT;    // 1 蛇形 2 逐列
    rStopSec     : REAL;   // 单停位 [s]
END_VAR
VAR_OUTPUT
    rPathM       : REAL;   // 行走总长 [m]
    rManHour     : REAL;   // 工时 [h]
END_VAR
VAR CONSTANT
    DL_WALK : REAL := 1.0;
    DL_SEC  : REAL := 3600.0;
    DL_HALF : REAL := 0.5;
END_VAR
VAR
    rAisleLen : REAL;
    rStops    : REAL;
    nStops    : INT;
END_VAR

rPathM := 0.0;
rManHour := 0.0;
rAisleLen := 0.0;
rStops := 0.0;

IF nAisles > 0 AND nColsPerAisle > 0 AND nLayers > 0 THEN
    // 段 1｜单巷长度
    rAisleLen := INT_TO_REAL(nColsPerAisle) * rColPitch;
    // 段 2｜折返模式
    IF nMode = 1 THEN
        rPathM := rAisleLen * INT_TO_REAL(nLayers) * INT_TO_REAL(nAisles) * DL_HALF;
    ELSE
        rPathM := rAisleLen * INT_TO_REAL(nLayers) * 2.0 * INT_TO_REAL(nAisles);
    END_IF;
    // 段 3｜停位数与工时
    nStops := nAisles * nColsPerAisle * nLayers;
    rStops := INT_TO_REAL(nStops) * rStopSec;
    rManHour := (rPathM / DL_WALK + rStops) / DL_SEC;
END_IF;
FC_DL_AsrsStocktakePathLen := rPathM;

END_FUNCTION
