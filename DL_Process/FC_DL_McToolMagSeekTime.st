(*==============================================================================
 * 组件名称 (Component)  : FC_DL_McToolMagSeekTime
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机床（加工辅助设备与换刀/测量层）
 * 功能 (Function)       :
 *   刀库（链式/圆盘）寻道时间与换刀总时间：由当前刀位与目标刀位算双向最短路，
 *   叠加松刀、换刀臂旋转、拉刀三段固定时间，给出本刀换刀总时长与是否超节拍。
 *   刀位号相近不等于时间相近——圆盘刀库跨零位的两个刀位往往比邻近刀位更快。

 * 溯源 (Origin)         : 道莅自研 · 依据 机床厂商 ATC 作业时序通用规程（链式/盘式刀库）、VDI 3200 加工中心换刀时间定义
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/INT/BOOL
 * 接口约定 (Contract)   : 刀位数、当前/目标刀位、单步时间 s、固定动作时间 s
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nMagSize   : INT                    ｜ 刀库刀位数
// [IN  ] nFromPos   : INT                    ｜ 当前（主轴上）刀位号，1 起
// [IN  ] nToPos     : INT                    ｜ 目标刀位号，1 起
// [IN  ] rStepSec   : REAL                   ｜ 单步寻道时间 [s/位]
// [IN  ] rArmSec    : REAL                   ｜ 换刀臂旋转+松开+拉紧固定时间 [s]
// [IN  ] rTargetSec : REAL                   ｜ 目标换刀节拍 [s]
// [OUT ] nPathLen   : INT                    ｜ 实际寻道步数（取最短路）
// [OUT ] rSeekSec   : REAL                   ｜ 寻道时间 [s]
// [OUT ] rTotalSec  : REAL                   ｜ 换刀总时间 [s]
// [OUT ] bOverCycle : BOOL                   ｜ TRUE = 超出目标节拍
// 计算口径 / formula:
//   d = |to − from| ；最短路 = min(d, nMagSize − d)
//   总时间 = 步数 × rStepSec + rArmSec ；超节拍 = 总时间 > rTargetSec
// 调用示例 / usage:
//   rT := FC_DL_McToolMagSeekTime(nMagSize := 24, nFromPos := 22, nToPos := 3,
//           rStepSec := 0.35, rArmSec := 2.4, rTargetSec := 4.0,
//           nPathLen => nP, rSeekSec => rS, rTotalSec => rT, bOverCycle => bO);
//     // |3−22|=19，跨零位取 5 步 → 1.75+2.4 = 4.15 s，超节拍
// 扫描周期 / scan: 每次换刀请求时一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_McToolMagSeekTime : REAL
VAR_INPUT
    nMagSize   : INT;    // 刀位数
    nFromPos   : INT;    // 当前刀位
    nToPos     : INT;    // 目标刀位
    rStepSec   : REAL;   // 单步时间 [s]
    rArmSec    : REAL;   // 固定动作时间 [s]
    rTargetSec : REAL;   // 目标节拍 [s]
END_VAR
VAR_OUTPUT
    nPathLen   : INT;    // 寻道步数
    rSeekSec   : REAL;   // 寻道时间 [s]
    rTotalSec  : REAL;   // 总时间 [s]
    bOverCycle : BOOL;   // 超节拍
END_VAR
VAR
    nD   : INT;
    nAlt : INT;
END_VAR

nPathLen := 0;
rSeekSec := 0.0;
rTotalSec := 0.0;
bOverCycle := FALSE;

IF nMagSize > 0 THEN
    // 段 1｜双向最短路
    nD := nToPos - nFromPos;
    IF nD < 0 THEN
        nD := -nD;
    END_IF;
    nAlt := nMagSize - nD;
    IF nAlt < nD THEN
        nPathLen := nAlt;
    ELSE
        nPathLen := nD;
    END_IF;

    // 段 2｜时间
    rSeekSec := INT_TO_REAL(nPathLen) * rStepSec;
    rTotalSec := rSeekSec + rArmSec;
    IF rTotalSec > rTargetSec THEN
        bOverCycle := TRUE;
    END_IF;
END_IF;
FC_DL_McToolMagSeekTime := rTotalSec;

END_FUNCTION
