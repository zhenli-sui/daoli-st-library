(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvDcAcRatio
 * 类型 (Type)           : FC（光伏容配比评估与超配分级）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·光伏
 * 功能 (Function)       : 容配比 = 直流装机 / 逆变器交流额定。超配是经济性设计
 *                         手段（用便宜组件替代逆变器容量），但过高会在正午
 *                         削峰。本件只给三个可靠输出：比值、超配等级、以及
 *                         "削峰存在性"的判断依据（是否长期触顶），**不编造**
 *                         年发电量损失系数——那必须由实测功率曲线积分得出。
 *                         现场价值：评审时用统一口径说清"超配多少算合理"，
 *                         避免拍脑袋定损失率。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 19964（光伏电站
 *                         接入技术规定：容配比与有功出力）与 NB/T 32004
 *                         （逆变器长期过载能力）的设计口径独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 超配等级：≤1.10 无超配｜1.10~1.35 常规超配（推荐）｜
 *                         >1.35 高超配（须核算削峰）。年损失必须由实测曲线算，
 *                         本件明确不给估算值，防止把经验系数当结论。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rDcKwp        : REAL ｜ 直流侧装机容量（kWp，组件标称之和）
// [IN   ] rAcKw         : REAL ｜ 逆变器交流额定容量（kW）
// [IN   ] rClipHoursPct : REAL ｜ 统计期内"触顶削峰"时长占比（%，由上层统计；0=未统计）
// [OUT  ] rRatio        : REAL ｜ 容配比（DC/AC）
// [OUT  ] nGrade        : INT  ｜ 0=无超配 1=常规超配 2=高超配
// [OUT  ] bClippingSeen : BOOL ｜ 已观察到明显削峰（时长占比 >1%）
// [OUT  ] bValid        : BOOL ｜ 入参合法
// 调用示例 / usage: FC_DL_PvDcAcRatio(rDcKwp := 1350.0, rAcKw := 1000.0,
//   rClipHoursPct := 0.4, rRatio => rR, nGrade => nG,
//   bClippingSeen => bClip, bValid => bOk);
//   IF bOk AND (nG = 2) AND bClip THEN 报"超配过高，须核算削峰损失" END_IF
// 扫描周期 / scan:   纯函数；设计核算时调用，或每日统计后调用一次
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PvDcAcRatio : INT
VAR_INPUT
    rDcKwp        : REAL;
    rAcKw         : REAL;
    rClipHoursPct : REAL;
END_VAR
VAR_OUTPUT
    rRatio        : REAL;
    nGrade        : INT;
    bClippingSeen : BOOL;
    bValid        : BOOL;
END_VAR

FC_DL_PvDcAcRatio := 0;
rRatio := 0.0;
nGrade := 0;
bClippingSeen := FALSE;
bValid := FALSE;

IF (rAcKw > 0.0) AND (rDcKwp > 0.0) THEN
    bValid := TRUE;
    rRatio := rDcKwp / rAcKw;

    IF rRatio <= 1.10 THEN
        nGrade := 0;
    ELSIF rRatio <= 1.35 THEN
        nGrade := 1;
    ELSE
        nGrade := 2;
    END_IF

    (* 时长占比 >1% 才算"明显削峰"，避免偶发触顶被当设计缺陷 *)
    bClippingSeen := (rClipHoursPct > 1.0);
END_IF

END_FUNCTION
