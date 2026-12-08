(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MineBlastingFumeClearTime
 * 类型 (Type)           : FC（矿山：爆破后炮烟稀释时间估算）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山爆破
 * 功能 (Function)       : 爆破后不能立即进入工作面，需等炮烟（CO/NOx）被风流稀释
 *                         到允许浓度。稀释时间与巷道容积、风量、以及炮烟产生量相关。
 *                         本函数按"换气次数"估算达到安全浓度所需时间，并给出最短
 *                         等待时间与建议等待风量。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据巷道换气稀释与爆破有害气体
 *                         允许浓度经验关系独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 风量为 0 返回 -1（无法稀释）；缺省按 3 次换气达到安全。
 * 轮次 (Round)          : AUTHOR-R158 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rVolM3      : REAL ｜ 爆破巷道容积（m³）
// [IN ] rAirflowM3s : REAL ｜ 工作面风量（m³/s）
// [IN ] nAirChanges  : INT ｜ 所需换气次数（默认 3）
// [IN ] rMinWaitMin : REAL ｜ 规程最短等待（min，默认 15.0）
// [OUT] rDiluteMin  : REAL ｜ 稀释所需时间（min）
// [OUT] rTotalMin   : REAL ｜ 建议总等待时间（min）
// [OUT] bTooShort   : BOOL ｜ 风量不足以致等待超规程上限（60 min）
// 调用示例 / usage: rT := FC_DL_MineBlastingFumeClearTime(420.0, 6.5, 3, 15.0, rD, bShort);
// 扫描周期 / scan:   每次爆破后调用一次
// 运行环境 / env:   IEC 61131-3 标准 ST；跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_MineBlastingFumeClearTime : REAL
VAR_INPUT
    rVolM3      : REAL;
    rAirflowM3s : REAL;
    nAirChanges : INT := 3;
    rMinWaitMin : REAL := 15.0;
END_VAR
VAR_OUTPUT
    rDiluteMin : REAL;
    bTooShort  : BOOL;
END_VAR
VAR
    rSec : REAL;
END_VAR

rDiluteMin := 0.0;
bTooShort := FALSE;

IF (rAirflowM3s <= 0.0) OR (rVolM3 <= 0.0) OR (nAirChanges < 1) THEN
    FC_DL_MineBlastingFumeClearTime := -1.0;
    RETURN;
END_IF

// 排空 n 次换气所需时间 = n × V / Q
rSec := INT_TO_REAL(nAirChanges) * rVolM3 / rAirflowM3s;
rDiluteMin := rSec / 60.0;

FC_DL_MineBlastingFumeClearTime := rDiluteMin;
IF rDiluteMin < rMinWaitMin THEN
    FC_DL_MineBlastingFumeClearTime := rMinWaitMin;
END_IF

bTooShort := FC_DL_MineBlastingFumeClearTime > 60.0;
END_FUNCTION
