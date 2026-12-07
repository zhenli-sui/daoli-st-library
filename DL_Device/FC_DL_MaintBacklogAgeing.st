(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MaintBacklogAgeing
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·维护积压
 * 功能 (Function)       :
 *   维护工单积压账龄：分 30/90 天两档统计，给均值与最老占比，超阈值升级。
 *   为什么用账龄而不是条数：积压 50 条全是本周新单是正常负荷，
 *   积压 50 条里有 8 条超 90 天是管理失效——两者的处置完全不同。
 *   均值会被新单稀释，所以同时给“超 90 天占比”，两个指标一起看才不会被平均掉。
 *   升级判据用“超 90 天条数 ≥3 或占比 ≥10%”，条数防小样本、占比防大样本，取或。
 *   本件只统计不派单；派单优先级需结合设备关键度，不在本件职责内。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据ISA-18.2-2016（过程工业报警系统管理）第 8/9/10/11 章、IEC 62682、EEMUA 191 第 4/6/7 节、NAMUR NA 102、GB/T 21109（过程工业安全仪表系统）、IEC 61508-1 表 A.1（诊断覆盖率）、ISO 14224（设备可靠性数据）、GB/T 19001 第 8.5 节（维护与不合格控制）；ISO 55000（资产管理）、GB/T 19001 第 8.5 节、TPM 计划维护账龄管理（JIPM 教材第 5 章）、ISO 14224
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；条数为 0 或样本越界返回 FALSE；账龄为负视为录入错误
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nItems        : INT                      ｜ 工单条数 1..16
// [IN  ] aAgeDays      : ARRAY[0..15] OF REAL     ｜ 各工单账龄 天
// [OUT ] nOver30       : INT                      ｜ 超 30 天条数
// [OUT ] nOver90       : INT                      ｜ 超 90 天条数
// [OUT ] fMeanAge      : REAL                     ｜ 平均账龄 天
// [OUT ] fOldPct       : REAL                     ｜ 超 90 天占比 %
// [OUT ] bEscalate     : BOOL                     ｜ 需升级（超 90 天 ≥3 条 或 占比 ≥10%）
// 计算口径 / formula: mean=Σage/n；over90 = count(age>90)；pct=over90/n×100
// 调用示例 / usage:
//   bOk := FC_DL_MaintBacklogAgeing(nItems := 12, aAgeDays := aAge,
//            nOver30 => n30, nOver90 => n90, fMeanAge => fM,
//            fOldPct => fPct, bEscalate => bEsc);
//   // 12 条中 7 条超 30 天、4 条超 90 天，均值 52 天 → 占比 33% → 升级
//   // 若只看均值 52 天，会觉得“不到两个月还行”，实际有 4 条烂了三个月以上
// 扫描周期 / scan:  每周核算一次；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MaintBacklogAgeing : BOOL
VAR_INPUT
    nItems         : INT;
    aAgeDays       : ARRAY[0..15] OF REAL;
END_VAR
VAR_OUTPUT
    nOver30        : INT;
    nOver90        : INT;
    fMeanAge       : REAL;
    fOldPct        : REAL;
    bEscalate      : BOOL;
END_VAR
VAR
    i              : INT;
    fSum           : REAL;
    n30            : INT;
    n90            : INT;
    fM             : REAL;
END_VAR
FC_DL_MaintBacklogAgeing := FALSE;
nOver30 := 0; nOver90 := 0; fMeanAge := 0.0; fOldPct := 0.0; bEscalate := FALSE;

// 段 1｜输入域
IF (nItems < 1) OR (nItems > 16) THEN
    RETURN;
END_IF;

// 段 2｜分档统计
fSum := 0.0;
n30 := 0;
n90 := 0;
FOR i := 0 TO nItems - 1 DO
    IF aAgeDays[i] < 0.0 THEN
        RETURN;
    END_IF;
    fSum := fSum + aAgeDays[i];
    IF aAgeDays[i] > 30.0 THEN
        n30 := n30 + 1;
    END_IF;
    IF aAgeDays[i] > 90.0 THEN
        n90 := n90 + 1;
    END_IF;
END_FOR;
nOver30 := n30;
nOver90 := n90;

// 段 3｜均值与老单占比（均值会被新单稀释，必须两个一起看）
fM := fSum / INT_TO_REAL(nItems);
fMeanAge := fM;
fOldPct := INT_TO_REAL(n90) / INT_TO_REAL(nItems) * 100.0;

// 段 4｜升级：条数防小样本、占比防大样本，取或
IF (n90 >= 3) OR (fOldPct >= 10.0) THEN
    bEscalate := TRUE;
END_IF;
FC_DL_MaintBacklogAgeing := TRUE;
END_FUNCTION
