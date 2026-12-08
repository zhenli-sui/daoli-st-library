(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagArchConstraintChk
 * 类型 (Type)           : FUNCTION : INT
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   IEC 61508 结构约束下的可达最高 SIL。
 *   按硬件容错度 HFT 与安全失效分数 SFF 查结构约束表，
 *   给出该子系统结构上允许的最高 SIL，并与目标 SIL 比较。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61508-2 表 2/表 3 结构约束（HFT × SFF → 最大 SIL）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : HFT 0..2；SFF 0..99.9 %；目标 SIL 1..4
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] nHft              : INT ｜ 硬件容错度 0..2
// [IN] rSffPct           : REAL ｜ 安全失效分数 %
// [IN] nTargetSil        : INT ｜ 目标 SIL 1..4
// [OUT] bAllowed          : BOOL ｜ 结构允许
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: HFT0:SFF<60→SIL2 60-90→SIL3 >=90→SIL3；HFT1:→SIL3/SIL4；HFT2→SIL4
// 调用示例 / usage:
//   nMax := FC_DL_DiagArchConstraintChk(0, 92.0, 2, bOk);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagArchConstraintChk : INT
VAR_INPUT
        nHft       : INT  ;  // HFT 0..2
        rSffPct    : REAL ;  // SFF %
        nTargetSil : INT  ;  // 目标 SIL

END_VAR
VAR_OUTPUT
        bAllowed : BOOL ;  // 允许
        bOk      : BOOL ;  // 参数合法

END_VAR
VAR
        nMaxSil : INT ;  // 结构上限
END_VAR
        bAllowed := FALSE;
        bOk := FALSE;
        IF (nHft < 0) OR (nHft > 2) THEN
            FC_DL_DiagArchConstraintChk := 0;
            RETURN;
        END_IF;
        IF (rSffPct < 0.0) OR (rSffPct > 99.9) THEN
            FC_DL_DiagArchConstraintChk := 0;
            RETURN;
        END_IF;
        IF (nTargetSil < 1) OR (nTargetSil > 4) THEN
            FC_DL_DiagArchConstraintChk := 0;
            RETURN;
        END_IF;
        (* 结构约束表：HFT 越高、SFF 越大，允许的 SIL 越高 *)
        IF nHft = 0 THEN
            IF rSffPct < 60.0 THEN
                nMaxSil := 2;
            ELSIF rSffPct < 90.0 THEN
                nMaxSil := 3;
            ELSE
                nMaxSil := 3;
            END_IF;
        ELSIF nHft = 1 THEN
            IF rSffPct < 60.0 THEN
                nMaxSil := 3;
            ELSIF rSffPct < 90.0 THEN
                nMaxSil := 3;
            ELSE
                nMaxSil := 4;
            END_IF;
        ELSE
            nMaxSil := 4;
        END_IF;
        bAllowed := nTargetSil <= nMaxSil;
        bOk := TRUE;
        FC_DL_DiagArchConstraintChk := nMaxSil;
END_FUNCTION
