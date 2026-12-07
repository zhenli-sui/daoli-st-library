(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasResinDryTimeCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   树脂干燥时间：一阶干燥动力学 m(t)=m_eq+(m0-m_eq)exp(-k t)，由初始含水率、平衡
 *   含水率与目标含水率反算所需干燥时间，与计划干燥时长比对判是否达标。
 * 溯源 (Origin)         : 道莅自研 · 依据《塑料注射成型模具设计手册》锁模力与冷却章、VDI 2544 注塑工艺、ISO 294 试样、DIN 16770 应力开裂、树脂干燥一阶动力学（PA/PET/PC 吸湿曲线） · 树脂干燥一阶动力学（PA/PET/PC 吸湿曲线）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : bValid 要求 m0>目标>平衡且 k>0；含水率单位 %（质量）
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rMoist0          : REAL                       ｜ 初始含水率 %
// [IN  ] rMoistEq         : REAL                       ｜ 平衡含水率 %
// [IN  ] rMoistTgt        : REAL                       ｜ 目标含水率 %
// [IN  ] rRateK           : REAL                       ｜ 干燥速率常数 1/h
// [IN  ] rPlanH           : REAL                       ｜ 计划干燥时长 h
// [OUT ] rTreqH           : REAL                       ｜ 所需干燥时间 h
// [OUT ] rGapH            : REAL                       ｜ 计划-需求 差 h
// [OUT ] iTier            : INT                        ｜ 0 达标 1 不足 9 非法
// [LOC ] bValid           : BOOL                       ｜ 入参有效
// [LOC ] bOK              : BOOL                       ｜ 判定通过
// [LOC ] rRatio           : REAL                       ｜ 水分比
// 计算口径 / formula: t=ln((m0-meq)/(mt-meq))/k
// 调用示例 / usage:
//   (* m0=0.20%，meq=0.02%，目标 0.05%，k=0.35/h -> 需 5.12 h；计划 4 h 不足 *)
//   FC_DL_PlasResinDryTimeCalc(0.20, 0.02, 0.05, 0.35, 4.0, rTreq, rGap, iTier);
// 扫描周期 / scan:  10 min 周期（干燥机料位与露点稳定后），不做桶内分层建模
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasResinDryTimeCalc : BOOL
VAR_INPUT
    rMoist0          : REAL                      ;  // 初始含水率 % / initial moisture
    rMoistEq         : REAL                      ;  // 平衡含水率 % / equilibrium moisture
    rMoistTgt        : REAL                      ;  // 目标含水率 % / target moisture
    rRateK           : REAL                      ;  // 干燥速率常数 1/h / drying rate
    rPlanH           : REAL                      ;  // 计划干燥时长 h / planned hours
END_VAR
VAR_OUTPUT
    rTreqH           : REAL                      ;  // 所需干燥时间 h / required time
    rGapH            : REAL                      ;  // 计划-需求 差 h / gap
    iTier            : INT                       ;  // 0 达标 1 不足 9 非法 / tier
END_VAR
VAR
    bValid           : BOOL                      ;  // 入参有效 / valid
    bOK              : BOOL                      ;  // 判定通过 / ok
    rRatio           : REAL                      ;  // 水分比 / moisture ratio
END_VAR

bValid := (rMoist0 > rMoistTgt) AND (rMoistTgt > rMoistEq) AND (rRateK > 0.0);
rTreqH := 0.0;
rGapH := 0.0;
iTier := 9;
bOK := FALSE;
IF bValid THEN
    rRatio := (rMoist0 - rMoistEq) / (rMoistTgt - rMoistEq);
    rTreqH := LN(rRatio) / rRateK;
    rGapH := rPlanH - rTreqH;
    IF rGapH < 0.0 THEN
        iTier := 1;
    ELSE
        iTier := 0;
        bOK := TRUE;
    END_IF;
END_IF;

END_FUNCTION
