(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SwroSpecificEnergyCalc
 * 类型 (Type)           : FUNCTION : REAL
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   海水淡化单位产水能耗核算。
 *   由高压泵耗电、产水量与回收率，算出单位产水能耗（kWh/m3），
 *   高于上限提示膜污染或泵效率下降。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 SWRO 单位能耗 = 耗电量/产水量（典型 3~5 kWh/m3）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 耗电量 0..100000 kWh；产水量 0..100000 m3；回收率 0..60 %；能耗上限 0..15 kWh/m3
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rPowerKwh         : REAL ｜ 耗电量 kWh
// [IN] rPermM3           : REAL ｜ 产水量 m3
// [IN] rRecoveryPct      : REAL ｜ 回收率 %
// [IN] rLimitKwh         : REAL ｜ 能耗上限 kWh/m3
// [OUT] rSecKwh           : REAL ｜ 单位产水能耗 kWh/m3
// [OUT] bOver             : BOOL ｜ 超上限
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: SEC=Power/Perm
// 调用示例 / usage:
//   rSec := FC_DL_SwroSpecificEnergyCalc(18000.0, 5000.0, 45.0, 4.5, rSec2, bOver, bOk);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SwroSpecificEnergyCalc : REAL
VAR_INPUT
    rPowerKwh    : REAL   ; // 耗电量 kWh
    rPermM3      : REAL   ; // 产水量 m3
    rRecoveryPct : REAL   ; // 回收率 %
    rLimitKwh    : REAL   ; // 能耗上限 kWh/m3

END_VAR
VAR_OUTPUT
    rSecKwh      : REAL   ; // 单位产水能耗 kWh/m3
    bOver        : BOOL   ; // 超上限
    bOk          : BOOL   ; // 参数合法

END_VAR
        rSecKwh := 0.0;
        bOver := FALSE;
        bOk := FALSE;
        (* 产水量为零说明计量异常，不能出结论 *)
        IF (rPermM3 <= 0.0) OR (rPowerKwh < 0.0) THEN
            RETURN;
        END_IF;
        IF (rRecoveryPct < 0.0) OR (rRecoveryPct > 60.0) THEN
            RETURN;
        END_IF;
        rSecKwh := rPowerKwh / rPermM3;
        bOver := rSecKwh > rLimitKwh;
        bOk := TRUE;
        FC_DL_SwroSpecificEnergyCalc := rSecKwh;
END_FUNCTION
