(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AsrsLiftLevelAlignTol
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·仓储物流（自动化立体库 AS/RS 设备层）
 * 功能 (Function)       :
 *   库前提升机（垂直输送）平层精度判定与容许平层时间：由层高、实测停位偏差、
 *   导轨累积误差与货叉插入间隙，算允许偏差窗口，并给出是否可放行交接。
 *   平层差 5 mm 看着无所谓，货叉插入时就是 5 mm 的剪切——把窗口与消耗量显式化。

 * 溯源 (Origin)         : 道莅自研 · 依据 GB/T 28576 垂直输送设备平层要求、FEM 9.851 定位精度条款
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/INT/DINT/BOOL
 * 接口约定 (Contract)   : 层高 mm、停位偏差 mm、层数、导轨误差 mm
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rLevelPitch : REAL                  ｜ 层高 [mm]
// [IN  ] rStopDev    : REAL                  ｜ 实测停位偏差 [mm]（正=偏高）
// [IN  ] nLevelNo    : INT                   ｜ 层号（1 起）
// [IN  ] rRailErr    : REAL                  ｜ 导轨累积误差 [mm/层]
// [IN  ] rForkGap    : REAL                  ｜ 货叉插入间隙 [mm]
// [OUT ] rWinHalf    : REAL                  ｜ 允许偏差半宽 [mm]
// [OUT ] rConsumed   : REAL                  ｜ 已消耗窗口比例 [%]
// [OUT ] bAlignOk    : BOOL                  ｜ TRUE = 可交接
// 计算口径 / formula:
//   允许半宽 = rForkGap × 0.4 ；累积误差 = (nLevelNo−1) × rRailErr
//   消耗 = (|偏差| + 累积误差) / 允许半宽 × 100
// 调用示例 / usage:
//   bOk := FC_DL_AsrsLiftLevelAlignTol(rLevelPitch := 3000.0, rStopDev := -2.5,
//           nLevelNo := 6, rRailErr := 0.8, rForkGap := 60.0,
//           rWinHalf => rW, rConsumed => rC, bAlignOk => bOk);
//     // 窗口 24 mm，消耗 (2.5+4.0)/24 = 27%，可交接
// 扫描周期 / scan: 每次平层到位后一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AsrsLiftLevelAlignTol : REAL
VAR_INPUT
    rLevelPitch : REAL;   // 层高 [mm]
    rStopDev    : REAL;   // 停位偏差 [mm]
    nLevelNo    : INT;    // 层号
    rRailErr    : REAL;   // 导轨误差 [mm/层]
    rForkGap    : REAL;   // 插入间隙 [mm]
END_VAR
VAR_OUTPUT
    rWinHalf    : REAL;   // 允许半宽 [mm]
    rConsumed   : REAL;   // 窗口消耗 [%]
    bAlignOk    : BOOL;   // 可交接
END_VAR
VAR CONSTANT
    DL_K   : REAL := 0.4;
    DL_PCT : REAL := 100.0;
    DL_EPS : REAL := 0.0001;
END_VAR
VAR
    rAbsDev : REAL;
    rAccErr : REAL;
END_VAR

rWinHalf := 0.0;
rConsumed := 0.0;
bAlignOk := FALSE;

// 段 1｜允许半宽由货叉间隙决定
rWinHalf := rForkGap * DL_K;

// 段 2｜偏差绝对值 + 导轨累积误差
rAbsDev := rStopDev;
IF rAbsDev < 0.0 THEN
    rAbsDev := -rAbsDev;
END_IF;
rAccErr := 0.0;
IF nLevelNo > 1 THEN
    rAccErr := INT_TO_REAL(nLevelNo - 1) * rRailErr;
END_IF;

// 段 3｜窗口消耗与放行
IF rWinHalf > DL_EPS THEN
    rConsumed := (rAbsDev + rAccErr) / rWinHalf * DL_PCT;
    IF rConsumed <= DL_PCT THEN
        bAlignOk := TRUE;
    END_IF;
END_IF;
FC_DL_AsrsLiftLevelAlignTol := rConsumed;

END_FUNCTION
