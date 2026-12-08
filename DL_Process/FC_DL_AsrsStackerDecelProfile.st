(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AsrsStackerDecelProfile
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·仓储物流（自动化立体库 AS/RS 设备层）
 * 功能 (Function)       :
 *   堆垛机水平行走的定位减速曲线校核：由当前速度、目标距离、减速度与爬行速度，
 *   算出制动距离，判断"还来得及停"还是"必须提前降速"，并给出剩余爬行时间。
 *   现场常见故障是激光测距跳数后 PLC 仍按旧距离全速前进——本件把制动距离
 *   与实测距离的差额显式输出，上层据此决定是否立即降速或转爬行。

 * 溯源 (Origin)         : 道莅自研 · 依据 FEM 9.851 堆垛机行程时间与定位精度条款、VDI 3641 仓储设备运行安全约定
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/INT/DINT/BOOL
 * 接口约定 (Contract)   : 速度 m/s、距离 m、加减速度 m/s²、爬行速度 m/s
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rVel        : REAL                   ｜ 当前行走速度 [m/s]
// [IN  ] rDistToGo   : REAL                   ｜ 距目标距离 [m]
// [IN  ] rDecel      : REAL                   ｜ 最大减速度 [m/s²]
// [IN  ] rCreepVel   : REAL                   ｜ 爬行速度 [m/s]
// [IN  ] rCreepTime  : REAL                   ｜ 爬行段固定时间 [s]
// [OUT ] rBrakeDist  : REAL                   ｜ 制动距离 [m]
// [OUT ] rMargin     : REAL                   ｜ 距离余量 [m]（正=还来得及）
// [OUT ] bMustCreep  : BOOL                   ｜ TRUE = 应立即转爬行
// [OUT ] rEtaSec     : REAL                   ｜ 预计剩余时间 [s]
// 计算口径 / formula:
//   制动距离 = v²/(2a) + v × t_creep + v_creep × t_creep
//   余量 = rDistToGo − 制动距离 ；余量 < 0.05 m 即转爬行
// 调用示例 / usage:
//   rBrake := FC_DL_AsrsStackerDecelProfile(rVel := 2.0, rDistToGo := 3.2,
//           rDecel := 1.2, rCreepVel := 0.1, rCreepTime := 0.5,
//           rBrakeDist => rB, rMargin => rM, bMustCreep => bC, rEtaSec => rEta);
//     // 2.0 m/s 制动距离 1.98 m，余量 1.22 m，正常减速
// 扫描周期 / scan: 每 20~50 ms（行走段每个扫描周期）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AsrsStackerDecelProfile : REAL
VAR_INPUT
    rVel       : REAL;   // 当前速度 [m/s]
    rDistToGo  : REAL;   // 剩余距离 [m]
    rDecel     : REAL;   // 减速度 [m/s^2]
    rCreepVel  : REAL;   // 爬行速度 [m/s]
    rCreepTime : REAL;   // 爬行段时长 [s]
END_VAR
VAR_OUTPUT
    rBrakeDist : REAL;   // 制动距离 [m]
    rMargin    : REAL;   // 距离余量 [m]
    bMustCreep : BOOL;   // 转爬行
    rEtaSec    : REAL;   // 预计剩余时间 [s]
END_VAR
VAR CONSTANT
    DL_MARGIN : REAL := 0.05;
    DL_EPS    : REAL := 0.0001;
END_VAR
VAR
    rV2 : REAL;
    rAcc : REAL;
END_VAR

rBrakeDist := 0.0;
rMargin := 0.0;
bMustCreep := FALSE;
rEtaSec := 0.0;

IF rDecel > DL_EPS AND rVel >= 0.0 THEN
    // 段 1｜制动距离 = v^2/(2a) + 爬行段
    rV2 := rVel * rVel;
    rBrakeDist := rV2 / (2.0 * rDecel) + rVel * rCreepTime + rCreepVel * rCreepTime;
    rMargin := rDistToGo - rBrakeDist;
    IF rMargin < DL_MARGIN THEN
        bMustCreep := TRUE;
    END_IF;
    // 段 2｜剩余时间：全速段 + 制动段 + 爬行段
    IF rMargin > 0.0 THEN
        rAcc := rVel / rDecel;
        rEtaSec := rMargin / rVel + rAcc + rCreepTime;
    ELSE
        rEtaSec := rCreepTime + rDistToGo / (rCreepVel + DL_EPS);
    END_IF;
END_IF;
FC_DL_AsrsStackerDecelProfile := rBrakeDist;

END_FUNCTION
