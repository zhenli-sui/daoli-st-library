(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AutoAndonResponseTime
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·汽车·总装安灯
 * 功能 (Function)       :
 *   ANDON 分级响应：按当前等级与已耗时，算出应升级到的等级与剩余时间。
 *   三级时限做成输入（典型 L1 5 min 班长、L2 15 min 主管、L3 30 min 厂长），
 *   因为不同工厂、不同线体的授权链条不同，写死会在跨厂复用时全错。
 *   升级是“逐级”的：已耗 20 min 的 L1 呼叫应直接落到 L3，不是只升一级——
 *   只升一级会让真正的问题在 L2 再耗 15 min，这正是安灯失效的典型原因。
 *   剩余时间为负表示已超时，bOverdue 置真，供看板变红。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 19804（焊接结构一般尺寸公差）、ISO 14373（点焊工艺评定）、AWS D8.9M（电阻点焊质量检验）、GB/T 9286（漆膜附着力）、ISO 12944（防腐涂装）、GB 24409（车辆涂料 VOC）、GB/T 16823（螺纹紧固件拧紧）、VDA 6.3（过程审核）、IATF 16949；ANDON 分级响应（精益生产安灯系统，VDI 2860）、IATF 16949 第 8.5.1.5 节、GB/T 19001 第 8.7 节（不合格输出控制）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；等级越界或时限非递增返回 FALSE；升级按逐级穿透而非单级
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nLevel        : INT                      ｜ 当前等级 1..3
// [IN  ] fElapsedMin   : REAL                     ｜ 自呼叫起已耗时 min
// [IN  ] fT1_min       : REAL                     ｜ L1 响应时限 min（典型 5）
// [IN  ] fT2_min       : REAL                     ｜ L2 响应时限 min（典型 15）
// [IN  ] fT3_min       : REAL                     ｜ L3 响应时限 min（典型 30）
// [OUT ] nEscalateTo   : INT                      ｜ 应升级到的等级 1..3
// [OUT ] fRemainMin    : REAL                     ｜ 当前等级剩余时间 min（负=已超时）
// [OUT ] bOverdue      : BOOL                     ｜ 已超当前等级时限
// [OUT ] bMaxLevel     : BOOL                     ｜ 已在 L3 且超时（需停线决策）
// 计算口径 / formula: tgt(n)=T1/T2/T3；escalate = 最大的 k 使 elapsed ≥ tgt(k)，否则 n
// 调用示例 / usage:
//   bOk := FC_DL_AutoAndonResponseTime(nLevel := 1, fElapsedMin := 20.0,
//            fT1_min := 5.0, fT2_min := 15.0, fT3_min := 30.0,
//            nEscalateTo => nE, fRemainMin => fR, bOverdue => bO, bMaxLevel => bM);
//   // 20 min 已过 T1(5) 与 T2(15) → 直接升到 L3，不是只升到 L2；
//   // 剩余 = 30−20 = 10 min，未超 L3 时限
// 扫描周期 / scan:  每 10~30 s 调用一次；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AutoAndonResponseTime : BOOL
VAR_INPUT
    nLevel         : INT;
    fElapsedMin    : REAL;
    fT1_min        : REAL;
    fT2_min        : REAL;
    fT3_min        : REAL;
END_VAR
VAR_OUTPUT
    nEscalateTo    : INT;
    fRemainMin     : REAL;
    bOverdue       : BOOL;
    bMaxLevel      : BOOL;
END_VAR
VAR
    nK             : INT;
    fTgt           : REAL;
    fT             : REAL;
END_VAR
FC_DL_AutoAndonResponseTime := FALSE;
nEscalateTo := 0; fRemainMin := 0.0; bOverdue := FALSE; bMaxLevel := FALSE;

// 段 1｜输入域：时限必须严格递增
IF (nLevel < 1) OR (nLevel > 3) THEN
    RETURN;
END_IF;
IF (fElapsedMin < 0.0) THEN
    RETURN;
END_IF;
IF (fT1_min <= 0.0) OR (fT2_min <= fT1_min) OR (fT3_min <= fT2_min) THEN
    RETURN;
END_IF;

// 段 2｜逐级穿透：已耗时同时越过 T1/T2 就直接落 L3
nK := nLevel;
IF fElapsedMin >= fT1_min THEN
    nK := 2;
END_IF;
IF fElapsedMin >= fT2_min THEN
    nK := 3;
END_IF;
IF nK < nLevel THEN
    nK := nLevel;
END_IF;
nEscalateTo := nK;

// 段 3｜当前等级剩余时间
IF nK = 1 THEN
    fT := fT1_min;
ELSIF nK = 2 THEN
    fT := fT2_min;
ELSE
    fT := fT3_min;
END_IF;
fRemainMin := fT - fElapsedMin;
IF fRemainMin < 0.0 THEN
    bOverdue := TRUE;
END_IF;

// 段 4｜已在最高级仍超时：需停线决策，单独标记
IF (nK = 3) AND bOverdue THEN
    bMaxLevel := TRUE;
END_IF;
FC_DL_AutoAndonResponseTime := TRUE;
END_FUNCTION
