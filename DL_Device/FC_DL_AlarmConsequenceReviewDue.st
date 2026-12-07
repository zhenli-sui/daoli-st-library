(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmConsequenceReviewDue
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·合理化复审
 * 功能 (Function)       :
 *   按后果等级算合理化复审到期：后果 1（无影响）365 天、2（轻微）180 天、3（较大）90 天、
 *   4（重大）30 天、5（安全）7 天，与 ALARP 的复审频次同向。
 *   与 AlarmRationalizationScore 的分工：那一件算“这条报警该不该保留”的评分，
 *   本件只算“上次复审到现在超期多少天”，两者串起来才是完整的合理化闭环。
 *   输出最大超期天数而不是布尔：超 1 天和超 300 天要的动作不一样，布尔会把信息抹平。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据ISA-18.2-2016（过程工业报警系统管理）第 9/10/11 章、EEMUA 191 第 4/6 节、IEC 62682（报警系统管理）、GB/T 21109（过程工业安全仪表系统）、NAMUR NA 102（报警管理）与 IEC 61508-1 表 A.1（诊断覆盖率）；ISA-18.2 第 9.4 节（合理化周期与复审）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 等级越界按 3 处理；超期天数 = 已过天数 − 周期，未超期为负
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nCnt          : INT                      ｜ 报警条数（1..32）
// [IN  ] aClass        : ARRAY[0..31] OF INT      ｜ 后果等级 1..5
// [IN  ] aDaysSince    : ARRAY[0..31] OF REAL     ｜ 距上次复审天数
// [OUT ] nDue          : INT                      ｜ 已到期条数
// [OUT ] fWorstOver    : REAL                     ｜ 最大超期天数（未超期给 0）
// [OUT ] nWorstIdx     : INT                      ｜ 最大超期条目序号
// [OUT ] bAnyDue       : BOOL                     ｜ 存在到期条目
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: period = f(class)；over = days − period；fWorstOver = max(over, 0)
// 调用示例 / usage:
//   bOk := FC_DL_AlarmConsequenceReviewDue(nCnt := 20, aClass := aCls, aDaysSince := aDays,
//            nDue => nD, fWorstOver => fW, nWorstIdx => nI, bAnyDue => bA, bOk => bV);
//   // 一条后果 5 的报警已 40 天未复审 → period 7、超期 33 天，优先处理
// 扫描周期 / scan:  每月一次批处理；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmConsequenceReviewDue : BOOL
VAR_INPUT
    nCnt           : INT;
    aClass         : ARRAY[0..31] OF INT;
    aDaysSince     : ARRAY[0..31] OF REAL;
END_VAR
VAR_OUTPUT
    nDue           : INT;
    fWorstOver     : REAL;
    nWorstIdx      : INT;
    bAnyDue        : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    i              : INT;
    nPer           : INT;
    fOver          : REAL;
END_VAR
bOk := FALSE; nDue := 0; fWorstOver := 0.0; nWorstIdx := -1; bAnyDue := FALSE;
IF (nCnt < 1) OR (nCnt > 32) THEN
    FC_DL_AlarmConsequenceReviewDue := FALSE;
    RETURN;
END_IF;

FOR i := 0 TO nCnt - 1 DO
    CASE aClass[i] OF
        1: nPer := 365;
        2: nPer := 180;
        3: nPer := 90;
        4: nPer := 30;
        5: nPer := 7;
    ELSE
        nPer := 90;
    END_CASE;
    fOver := aDaysSince[i] - INT_TO_REAL(nPer);
    IF fOver >= 0.0 THEN
        nDue := nDue + 1;
        IF fOver > fWorstOver THEN
            fWorstOver := fOver;
            nWorstIdx := i;
        END_IF;
    END_IF;
END_FOR;

bAnyDue := (nDue > 0);
bOk := TRUE;
FC_DL_AlarmConsequenceReviewDue := bOk;
END_FUNCTION
