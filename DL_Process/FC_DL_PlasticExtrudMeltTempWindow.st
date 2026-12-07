(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasticExtrudMeltTempWindow
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·橡塑挤出（熔温窗口与超差积分）
 * 功能 (Function)       :
 *   熔体温度窗口 + 超差积分（°C·min）。单点超温不判废，但累计超温会降解、析出、发黄；
 *   本件把"超了多少 × 超了多久"积起来，给一个可比的降解负荷值。
 * 溯源 (Origin)         : 道莅自研 · 依据 <塑料热降解与停留时间> 第 3 节温度-时间等效 与 <挤出工艺卡> 熔温窗口
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 温度 °C、周期 s；上限由材料牌号给定（PP 260、PE 280、PC 320 量级）
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
//   rMeltC       当前熔体温度 [°C]
//   rLoC         窗口下限 [°C]
//   rHiC         窗口上限 [°C]
//   rDtS         本周期时长 [s]（即扫描周期）
//   rOverMinAcc  调用方保留的累计超温积分 [°C·min]（回填，便于跨周期累加）
//   rOverLimit   超温积分上限 [°C·min]（工艺给定）
// 计算口径 / formula:
//   over = max(0, melt-hi) + max(0, lo-melt)       本周期超温量
//   acc  = over_min_acc + over × dt/60             累计 °C·min
//   判定 = (melt 在窗口内) AND (acc <= limit)
// 调用示例 / usage:
//   bOk := FC_DL_PlasticExtrudMeltTempWindow(rMeltC := 268.0, rLoC := 240.0, rHiC := 260.0,
//           rDtS := 1.0, rOverMinAcc := 12.0, rOverLimit := 30.0,
//           rAccOut => rAcc, bOverHi => bHi, bOverLo => bLo);
// 扫描周期 / 每扫描周期（1 s 或 100 ms，随控制器任务）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasticExtrudMeltTempWindow : BOOL
VAR_INPUT
    rMeltC       : REAL;   // 熔体温度 [°C]
    rLoC         : REAL;   // 窗口下限 [°C]
    rHiC         : REAL;   // 窗口上限 [°C]
    rDtS         : REAL;   // 周期 [s]
    rOverMinAcc  : REAL;   // 历史累计超温 [°C·min]
    rOverLimit   : REAL;   // 累计上限 [°C·min]
END_VAR
VAR_OUTPUT
    rAccOut      : REAL;   // 本周期末累计 [°C·min]
    rOverC       : REAL;   // 本周期超温量 [°C]
    bOverHi      : BOOL;   // TRUE = 超上限
    bOverLo      : BOOL;   // TRUE = 低于下限（欠塑化）
END_VAR
VAR CONSTANT
    DL_60   : REAL := 60.0;
    DL_ZERO : REAL := 0.0;
END_VAR
VAR
    rInWin : BOOL;
END_VAR

// 段 1｜预置
rOverC := 0.0;
bOverHi := FALSE;
bOverLo := FALSE;
rInWin := FALSE;

// 段 2｜窗口内判定
IF (rMeltC >= rLoC) AND (rMeltC <= rHiC) THEN
    rInWin := TRUE;
END_IF;

// 段 3｜超温量（两侧分开，欠温不等于降解）
IF rMeltC > rHiC THEN
    rOverC := rMeltC - rHiC;
    bOverHi := TRUE;
ELSIF rMeltC < rLoC THEN
    rOverC := rLoC - rMeltC;
    bOverLo := TRUE;
END_IF;

// 段 4｜积分（欠温不记降解负荷，只记超上限那部分）
rAccOut := rOverMinAcc;
IF bOverHi AND (rDtS > DL_ZERO) THEN
    rAccOut := rOverMinAcc + rOverC * rDtS / DL_60;
END_IF;

FC_DL_PlasticExtrudMeltTempWindow := rInWin AND (rAccOut <= rOverLimit);
END_FUNCTION
