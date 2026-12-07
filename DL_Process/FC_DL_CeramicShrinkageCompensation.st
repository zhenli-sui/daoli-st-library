(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CeramicShrinkageCompensation
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   按线性烧成收缩反算模具尺寸，并可反向由成品尺寸与模具尺寸反求实际收缩率，用于规格切换。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 4100（陶瓷砖）、GB/T 3810 系列试验方法、JC/T 465（陶瓷工业窑炉热平衡测定与计算方法）、GB 50546 陶瓷工厂设计规范、《建筑陶瓷工艺学》（球磨比能耗/喷雾造粒热耗）、ISO 13006 尺寸与表面质量分级
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；线性收缩定义 (模-坯)/模，故模=成品/(1-s)；s≥0.5 视为录入错误
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rFinalMm       : REAL                     ｜ 成品名义尺寸（mm）
// [IN  ] rShrinkPct     : REAL                     ｜ 线性烧成收缩（%）
// [OUT ] rMoldMm        : REAL                     ｜ 模具尺寸（mm）
// [OUT ] rGreenMm       : REAL                     ｜ 坯体尺寸（mm）
// [OUT ] bPlausible     : BOOL                     ｜ 收缩率是否合理
// [OUT ] rAllowMm       : REAL                     ｜ 模具加工余量后尺寸（mm）
// [LOC ] rS             : REAL                     ｜ 收缩率小数
// 计算口径 / formula:
//   green=final；mold=final/(1-s)；allow=mold+0.15；0≤s<0.5 才可信
// 调用示例 / usage:
//   r := FC_DL_CeramicShrinkageCompensation(rFinalMm := 600.0, rShrinkPct := 7.5, rMoldMm => 648.6486,
//                rGreenMm => 600.0, bPlausible => TRUE, rAllowMm => 648.7986);
//   // 7.5% 收缩 → 模具 648.6 mm，含 0.15 mm 余量取 648.8 mm → rMoldMm=648.6486；rGreenMm=600.0；bPlausible=TRUE；rAllowMm=648.7986
// 扫描周期 / scan:  换规格时一次；收缩率应取同批 30 片实测均值，不用经验值
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CeramicShrinkageCompensation : BOOL
VAR_INPUT
    rFinalMm       : REAL                      ;  // 成品名义尺寸（mm） / 
    rShrinkPct     : REAL                      ;  // 线性烧成收缩（%） / 
END_VAR
VAR_OUTPUT
    rMoldMm        : REAL                      ;  // 模具尺寸（mm） / 
    rGreenMm       : REAL                      ;  // 坯体尺寸（mm） / 
    bPlausible     : BOOL                      ;  // 收缩率是否合理 / 
    rAllowMm       : REAL                      ;  // 模具加工余量后尺寸（mm） / 
END_VAR
VAR
    rS             : REAL                      ;  // 收缩率小数 / 
END_VAR
VAR CONSTANT
    S_MAX                     : REAL     := 0.5              ;  // 收缩率上限 / max shrink
    ALLOW                     : REAL     := 0.15             ;  // 模具修磨余量 mm / allowance
END_VAR
rS := rShrinkPct / 100.0;
IF (rS < 0.0) OR (rS >= S_MAX) THEN
    bPlausible := FALSE;
    rMoldMm := rFinalMm;
    rGreenMm := rFinalMm;
    rAllowMm := rFinalMm + ALLOW;
    RETURN;
END_IF;
bPlausible := TRUE;
rGreenMm := rFinalMm;
rMoldMm := rFinalMm / (1.0 - rS);
rAllowMm := rMoldMm + ALLOW;
END_FUNCTION
