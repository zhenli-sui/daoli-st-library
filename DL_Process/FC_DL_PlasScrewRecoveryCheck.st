(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasScrewRecoveryCheck
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   塑化（熔胶）能力校核：单模所需塑化量折成 kg/h，与机台塑化能力比对；
 *   要求塑化能力 >= 1.1 倍需求，否则冷却时间内熔胶不完，实际周期被拉长。
 * 溯源 (Origin)         : 道莅自研 · 依据《塑料注射成型模具设计手册》锁模力与冷却章、VDI 2544 注塑工艺、ISO 294 试样、DIN 16770 应力开裂、树脂干燥一阶动力学（PA/PET/PC 吸湿曲线） · 第 4 章塑化单元
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : bValid 要求射出量/周期/能力>0；余量 <1.1 判塑化不足
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rShotG           : REAL                       ｜ 单模射出量 g
// [IN  ] rCycleS          : REAL                       ｜ 可用熔胶时间 s（≈冷却+开合模）
// [IN  ] rCapacityKgh     : REAL                       ｜ 机台塑化能力 kg/h
// [OUT ] rNeedKgh         : REAL                       ｜ 需求塑化速率 kg/h
// [OUT ] rMargin          : REAL                       ｜ 能力余量倍数
// [OUT ] iTier            : INT                        ｜ 0 充足 1 不足 9 非法
// [LOC ] bValid           : BOOL                       ｜ 入参有效
// [LOC ] bOK              : BOOL                       ｜ 判定通过
// 计算口径 / formula: need_kg_h=shot_g*3600/(cycle_s*1000)；margin=cap/need
// 调用示例 / usage:
//   (* 85 g，12 s -> 需 25.5 kg/h；机台 35 kg/h -> 余量 1.37 充足 *)
//   FC_DL_PlasScrewRecoveryCheck(85.0, 12.0, 35.0, rNeed, rMargin, iTier);
// 扫描周期 / scan:  每模一次；塑化段实际时间由调用方计时回填
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasScrewRecoveryCheck : BOOL
VAR_INPUT
    rShotG           : REAL                      ;  // 单模射出量 g / shot weight
    rCycleS          : REAL                      ;  // 可用熔胶时间 s（≈冷却+开合模） / available time
    rCapacityKgh     : REAL                      ;  // 机台塑化能力 kg/h / plasticising capacity
END_VAR
VAR_OUTPUT
    rNeedKgh         : REAL                      ;  // 需求塑化速率 kg/h / required rate
    rMargin          : REAL                      ;  // 能力余量倍数 / margin
    iTier            : INT                       ;  // 0 充足 1 不足 9 非法 / tier
END_VAR
VAR
    bValid           : BOOL                      ;  // 入参有效 / valid
    bOK              : BOOL                      ;  // 判定通过 / ok
END_VAR

bValid := (rShotG > 0.0) AND (rCycleS > 0.0) AND (rCapacityKgh > 0.0);
rNeedKgh := 0.0;
rMargin := 0.0;
iTier := 9;
bOK := FALSE;
IF bValid THEN
    rNeedKgh := rShotG * 3600.0 / (rCycleS * 1000.0);
    rMargin := rCapacityKgh / rNeedKgh;
    IF rMargin < 1.1 THEN
        iTier := 1;
    ELSE
        iTier := 0;
        bOK := TRUE;
    END_IF;
END_IF;

END_FUNCTION
