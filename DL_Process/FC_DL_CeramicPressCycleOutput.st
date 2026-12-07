(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CeramicPressCycleOutput
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   压机成型工序产能核算：按压制节拍、模腔数与时间开动率折算小时产量与日产量。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 4100（陶瓷砖）、GB/T 3810 系列试验方法、JC/T 465（陶瓷工业窑炉热平衡测定与计算方法）、GB 50546 陶瓷工厂设计规范、《建筑陶瓷工艺学》（球磨比能耗/喷雾造粒热耗）、ISO 13006 尺寸与表面质量分级
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；开动率含换模与擦模停机，不含后道不合格返工
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rCycleS        : REAL                     ｜ 单次压制节拍（s，含上下料）
// [IN  ] nCavities      : INT                      ｜ 模腔数
// [IN  ] rOeePct        : REAL                     ｜ 时间开动率（%）
// [IN  ] rHoursDay      : REAL                     ｜ 日有效工时（h）
// [OUT ] rPcsHour       : REAL                     ｜ 小时产量（片/h）
// [OUT ] rPcsDay        : REAL                     ｜ 日产量（片/日）
// [OUT ] rStrokesHour   : REAL                     ｜ 小时压制次数
// [OUT ] bCycleValid    : BOOL                     ｜ 节拍是否有效
// [LOC ] rStrokes       : REAL                     ｜ 小时冲次
// [LOC ] rCav           : REAL                     ｜ 模腔数
// 计算口径 / formula:
//   strokes=3600/cycle；pcs/h=strokes*cav*oee/100；pcs/day=pcs/h*hours
// 调用示例 / usage:
//   r := FC_DL_CeramicPressCycleOutput(rCycleS := 8.0, nCavities := 4, rOeePct := 92.0,
//                rHoursDay := 22.0, rPcsHour => 1656.0, rPcsDay => 36432.0,
//                rStrokesHour => 450.0, bCycleValid => TRUE);
//   // 450 冲/h × 4 腔 × 92% → 1,656 片/h，22 h 出 36,432 片 → rPcsHour=1656.0；rPcsDay=36432.0；rStrokesHour=450.0；bCycleValid=TRUE
// 扫描周期 / scan:  每次换规格或每班一次；节拍变化超过 ±10% 需重新核算
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CeramicPressCycleOutput : BOOL
VAR_INPUT
    rCycleS        : REAL                      ;  // 单次压制节拍（s，含上下料） / 
    nCavities      : INT                       ;  // 模腔数 / 
    rOeePct        : REAL                      ;  // 时间开动率（%） / 
    rHoursDay      : REAL                      ;  // 日有效工时（h） / 
END_VAR
VAR_OUTPUT
    rPcsHour       : REAL                      ;  // 小时产量（片/h） / 
    rPcsDay        : REAL                      ;  // 日产量（片/日） / 
    rStrokesHour   : REAL                      ;  // 小时压制次数 / 
    bCycleValid    : BOOL                      ;  // 节拍是否有效 / 
END_VAR
VAR
    rStrokes       : REAL                      ;  // 小时冲次 / 
    rCav           : REAL                      ;  // 模腔数 / 
END_VAR
VAR CONSTANT
    CYC_MIN                   : REAL     := 0.5              ;  // 最小节拍（s） / min cycle
END_VAR
bCycleValid := rCycleS >= CYC_MIN;
IF bCycleValid THEN
    rStrokes := 3600.0 / rCycleS;
ELSE
    rStrokes := 0.0;
END_IF;
IF nCavities < 1 THEN
    rCav := 1.0;
ELSE
    rCav := INT_TO_REAL(nCavities);
END_IF;
rStrokesHour := rStrokes;
rPcsHour := rStrokes * rCav * rOeePct / 100.0;
rPcsDay := rPcsHour * rHoursDay;
END_FUNCTION
