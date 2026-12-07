(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmToWorkOrderCycle
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·闭环治理
 * 功能 (Function)       :
 *   报警→工单的闭环时长统计：平均处理小时、仍挂起条数、超目标条数。
 *   口径关键：aCloseH 用 0 表示“仍未关闭”，不能用负数——负值在排序/均值里会造假。
 *   均值只对已关闭条目求，挂起条目不参与：把挂起按 0 计入会把均值拉低，正好掩盖积压。
 *   超目标用 nOverTgt / 已关闭条数，不用总条数，否则积压越多指标越好看。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据ISA-18.2-2016（过程工业报警系统管理）第 9/10/11 章、EEMUA 191 第 4/6 节、IEC 62682（报警系统管理）、GB/T 21109（过程工业安全仪表系统）、NAMUR NA 102（报警管理）与 IEC 61508-1 表 A.1（诊断覆盖率）；ISA-18.2 第 11.5 节（报警与工单联动）、ISO 55001 第 10 章（维护绩效）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : aCloseH=0 视为未关闭；无已关闭条目时均值给 0 并置 bNoClose
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nCnt          : INT                      ｜ 条目数（1..32）
// [IN  ] aOpenH        : ARRAY[0..31] OF REAL     ｜ 报警发生到现在的时长 小时
// [IN  ] aCloseH       : ARRAY[0..31] OF REAL     ｜ 关闭耗时 小时（0=未关闭）
// [IN  ] fTargetH      : REAL                     ｜ 闭环目标小时（典型 24）
// [OUT ] fAvgH         : REAL                     ｜ 已关闭条目平均耗时
// [OUT ] nStillOpen    : INT                      ｜ 仍未关闭条数
// [OUT ] nOverTgt      : INT                      ｜ 已关闭但超目标条数
// [OUT ] bNoClose      : BOOL                     ｜ 没有任何已关闭条目
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: avg = Σclose_h / #closed；over = #{closed > target}
// 调用示例 / usage:
//   bOk := FC_DL_AlarmToWorkOrderCycle(nCnt := 10, aOpenH := aOpen, aCloseH := aClose,
//            fTargetH := 24.0, fAvgH => fA, nStillOpen => nS, nOverTgt => nO,
//            bNoClose => bN, bOk => bV);
//   // 10 条中 7 条已关（均 18.5 h，2 条超 24 h）、3 条挂起 → 平均 18.5、超目标 2
// 扫描周期 / scan:  每日一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmToWorkOrderCycle : BOOL
VAR_INPUT
    nCnt           : INT;
    aOpenH         : ARRAY[0..31] OF REAL;
    aCloseH        : ARRAY[0..31] OF REAL;
    fTargetH       : REAL;
END_VAR
VAR_OUTPUT
    fAvgH          : REAL;
    nStillOpen     : INT;
    nOverTgt       : INT;
    bNoClose       : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    i              : INT;
    nClosed        : INT;
    fSum           : REAL;
END_VAR
bOk := FALSE; fAvgH := 0.0; nStillOpen := 0; nOverTgt := 0; bNoClose := TRUE;
IF (nCnt < 1) OR (nCnt > 32) OR (fTargetH <= 0.0) THEN
    FC_DL_AlarmToWorkOrderCycle := FALSE;
    RETURN;
END_IF;

nClosed := 0; fSum := 0.0;
FOR i := 0 TO nCnt - 1 DO
    IF (aCloseH[i] <= 0.0) THEN
        nStillOpen := nStillOpen + 1;
    ELSE
        nClosed := nClosed + 1;
        fSum := fSum + aCloseH[i];
        IF aCloseH[i] > fTargetH THEN
            nOverTgt := nOverTgt + 1;
        END_IF;
    END_IF;
END_FOR;

IF nClosed > 0 THEN
    fAvgH := fSum / INT_TO_REAL(nClosed);
    bNoClose := FALSE;
END_IF;

bOk := TRUE;
FC_DL_AlarmToWorkOrderCycle := bOk;
END_FUNCTION
