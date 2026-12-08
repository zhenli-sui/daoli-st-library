(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmPriorityMatrixChk
 * 类型 (Type)           : FUNCTION : INT
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   报警优先级矩阵一致性检查。
 *   按后果严重度与允许响应时间查矩阵得推荐优先级，与组态优先级比较，
 *   输出推荐值与是否合规，用于报警合理化评审。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA 18.2 报警合理化（后果 × 响应时间 → 优先级）矩阵方法
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 后果 0..3；响应时间 1..3600 s；组态优先级 1..4
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] nConsequence      : INT ｜ 0 无 1 轻 2 中 3 重
// [IN] nResponseSec      : INT ｜ 允许响应时间 s
// [IN] nConfiguredPri    : INT ｜ 组态优先级 1..4
// [OUT] bCompliant        : BOOL ｜ 与矩阵一致
// 计算口径 / formula: 重后果→1；中后果且响应<60s→2；中后果→3；轻→3；无→4
// 调用示例 / usage:
//   nRec := FC_DL_AlarmPriorityMatrixChk(2, 45, 2, bOk);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmPriorityMatrixChk : INT
VAR_INPUT
        nConsequence   : INT ;  // 后果等级
        nResponseSec   : INT ;  // 允许响应时间 s
        nConfiguredPri : INT ;  // 组态优先级

END_VAR
VAR_OUTPUT
        bCompliant : BOOL ;  // 合规

END_VAR
VAR
        nRec : INT ;  // 推荐优先级
END_VAR
        bCompliant := FALSE;
        IF (nConsequence < 0) OR (nConsequence > 3) THEN
            FC_DL_AlarmPriorityMatrixChk := 0;
            RETURN;
        END_IF;
        IF (nResponseSec <= 0) OR (nConfiguredPri < 1) OR (nConfiguredPri > 4) THEN
            FC_DL_AlarmPriorityMatrixChk := 0;
            RETURN;
        END_IF;
        (* 后果等级决定基线，响应时间在一次级上再收紧 *)
        IF nConsequence = 3 THEN
            nRec := 1;
        ELSIF nConsequence = 2 THEN
            IF nResponseSec <= 60 THEN
                nRec := 2;
            ELSE
                nRec := 3;
            END_IF;
        ELSIF nConsequence = 1 THEN
            nRec := 3;
        ELSE
            nRec := 4;
        END_IF;
        bCompliant := nRec = nConfiguredPri;
        FC_DL_AlarmPriorityMatrixChk := nRec;
END_FUNCTION
