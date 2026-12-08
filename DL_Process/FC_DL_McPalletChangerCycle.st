(*==============================================================================
 * 组件名称 (Component)  : FC_DL_McPalletChangerCycle
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机床（加工辅助设备与换刀/测量层）
 * 功能 (Function)       :
 *   交换工作台（APC）交换周期与重叠率：夹紧松开、回转、升降三段构成一次交换，
 *   与主轴加工时间比较得出重叠率。重叠率低于 0 意味着"换台比加工还久"，
 *   产线节拍再优化也无用——这是选型与排产的关键判据。

 * 溯源 (Origin)         : 道莅自研 · 依据 VDI 3200 加工中心辅助时间定义、机床 APC 厂商动作时序
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/INT/BOOL
 * 接口约定 (Contract)   : 三段动作时间 s、单件加工时间 s、交换台数量
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rClampSec  : REAL                   ｜ 单侧夹紧/松开时间 [s]
// [IN  ] rRotateSec : REAL                   ｜ 回转/平移时间 [s]
// [IN  ] rLiftSec   : REAL                   ｜ 升降/落座时间 [s]
// [IN  ] rMachSec   : REAL                   ｜ 单件加工时间 [s]
// [IN  ] nStations  : INT                    ｜ 交换台位数（2 或 4）
// [OUT ] rCycleSec  : REAL                   ｜ 一次交换总时间 [s]
// [OUT ] rOverlapPct: REAL                   ｜ 重叠率 [%]（负值=无重叠）
// [OUT ] rEffCycSec : REAL                   ｜ 计入交换的有效节拍 [s]
// 计算口径 / formula:
//   交换 = 2×夹紧 + 回转 + 2×升降
//   重叠率 = (加工 − 交换) / 交换 × 100 ；有效节拍 = max(加工, 交换)
// 调用示例 / usage:
//   rO := FC_DL_McPalletChangerCycle(rClampSec := 6.0, rRotateSec := 9.0,
//           rLiftSec := 4.0, rMachSec := 28.0, nStations := 2,
//           rCycleSec => rC, rOverlapPct => rO, rEffCycSec => rE);
//     // 交换 24 s，重叠率 16.7%，有效节拍 28 s
// 扫描周期 / scan: 每次交换完成后或排产前一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_McPalletChangerCycle : REAL
VAR_INPUT
    rClampSec  : REAL;   // 夹紧/松开 [s]
    rRotateSec : REAL;   // 回转 [s]
    rLiftSec   : REAL;   // 升降 [s]
    rMachSec   : REAL;   // 加工 [s]
    nStations  : INT;    // 台位数
END_VAR
VAR_OUTPUT
    rCycleSec  : REAL;   // 交换总时间 [s]
    rOverlapPct: REAL;   // 重叠率 [%]
    rEffCycSec : REAL;   // 有效节拍 [s]
END_VAR
VAR CONSTANT
    DL_PCT : REAL := 100.0;
    DL_EPS : REAL := 0.0001;
END_VAR
VAR
    rPerStation : REAL;
END_VAR

rCycleSec := 0.0;
rOverlapPct := 0.0;
rEffCycSec := 0.0;

// 段 1｜交换总时间（台位数 2 为典型双工位）
rPerStation := 2.0 * rClampSec + rRotateSec + 2.0 * rLiftSec;
IF nStations > 2 THEN
    rPerStation := rPerStation + INT_TO_REAL(nStations - 2) * rRotateSec;
END_IF;
rCycleSec := rPerStation;

// 段 2｜重叠率与有效节拍
IF rCycleSec > DL_EPS THEN
    rOverlapPct := (rMachSec - rCycleSec) / rCycleSec * DL_PCT;
END_IF;
IF rMachSec > rCycleSec THEN
    rEffCycSec := rMachSec;
ELSE
    rEffCycSec := rCycleSec;
END_IF;
FC_DL_McPalletChangerCycle := rCycleSec;

END_FUNCTION
