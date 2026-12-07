(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FaultCodeClassify
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警诊断·故障码字典
 * 功能 (Function)       :
 *   故障码分段分类：把驱动器/仪表的整数故障码按三段区间映射到类别与严重度，
 *      段外一律 unknown（不猜）。严重度按"码段越低越严重"的设备约定给定（严重度 = 4−类别）。
 *      为什么不在 HMI 侧查表：HMI 查表要维护第二份字典，两侧必然漂移；
 *      分类放控制器，HMI 只显示，字典只有一份。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61800-7 驱动故障码分段惯例、ISA-18.2 严重度分级、厂商手册故障码章节通用格式
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT
 * 接口约定 (Contract)   : 输入故障码与三段区间边界，输出类别（1..3，0=未知）、严重度（3..1，0=未知）、是否命中
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nCode          : INT      ｜ 故障码
// [IN  ] nLo1           : INT      ｜ 第1段下界
// [IN  ] nLo2           : INT      ｜ 第2段下界
// [IN  ] nLo3           : INT      ｜ 第3段下界
// [IN  ] nHi1           : INT      ｜ 第1段上界
// [IN  ] nHi2           : INT      ｜ 第2段上界
// [IN  ] nHi3           : INT      ｜ 第3段上界
// [OUT ] nClass         : INT      ｜ 类别 0=未知
// [OUT ] nSeverity      : INT      ｜ 严重度 0=未知
// [OUT ] bKnown         : BOOL     ｜ 命中
// [LOC ] k              : INT      ｜ 段号
// 计算口径 / formula:
//   类 k 当且仅当 lo_k ≤ code ≤ hi_k；严重度 = 4 − 类别；未命中 → 0
// 调用示例 / usage:
//   bV := FC_DL_FaultCodeClassify(nCode := 4112, nLo1 := 4096, nLo2 := 4352,
//                 nLo3 := 4608, nHi1 := 4351, nHi2 := 4607,
//                 nHi3 := 4863, nClass => 1, nSeverity => 3,
//                 bKnown => TRUE);
//         // 4112 落在第 1 段：类别 1、严重度 3：nClass=1；nSeverity=3；bKnown=TRUE
// 扫描周期 / scan:  故障码变化即调用；每 100 ms 报警任务周期执行，纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FaultCodeClassify : BOOL
VAR_INPUT
    nCode          : INT                     ;  // 故障码 / Fault code
    nLo1           : INT                     ;  // 第1段下界 / Band 1 low
    nLo2           : INT                     ;  // 第2段下界 / Band 2 low
    nLo3           : INT                     ;  // 第3段下界 / Band 3 low
    nHi1           : INT                     ;  // 第1段上界 / Band 1 high
    nHi2           : INT                     ;  // 第2段上界 / Band 2 high
    nHi3           : INT                     ;  // 第3段上界 / Band 3 high
END_VAR
VAR_OUTPUT
    nClass         : INT                     ;  // 类别 0=未知 / Class
    nSeverity      : INT                     ;  // 严重度 0=未知 / Severity
    bKnown         : BOOL                    ;  // 命中 / Known
END_VAR
VAR
    k              : INT                     ;  // 段号 / Band index
END_VAR
VAR CONSTANT
    DL_B5_SEV_BASE            : INT      := 4                ;  // 严重度基准（4−类别） / Severity base
END_VAR
(* 段 0：出口预置 *)
FC_DL_FaultCodeClassify := FALSE;
nClass := 0; nSeverity := 0; bKnown := FALSE;

(* 段 1：段边界合法性（下界须 ≤ 上界，否则该段弃用） *)
IF nCode < 0 THEN RETURN; END_IF;

(* 段 2：三段顺序判定，命中即返回 *)
IF (nLo1 <= nHi1) AND (nCode >= nLo1) AND (nCode <= nHi1) THEN
    nClass := 1; nSeverity := DL_B5_SEV_BASE - 1; bKnown := TRUE;
    FC_DL_FaultCodeClassify := TRUE; RETURN;
END_IF;
IF (nLo2 <= nHi2) AND (nCode >= nLo2) AND (nCode <= nHi2) THEN
    nClass := 2; nSeverity := DL_B5_SEV_BASE - 2; bKnown := TRUE;
    FC_DL_FaultCodeClassify := TRUE; RETURN;
END_IF;
IF (nLo3 <= nHi3) AND (nCode >= nLo3) AND (nCode <= nHi3) THEN
    nClass := 3; nSeverity := DL_B5_SEV_BASE - 3; bKnown := TRUE;
    FC_DL_FaultCodeClassify := TRUE; RETURN;
END_IF;

(* 段 3：未命中（不猜类别，交人工） *)
nClass := 0; nSeverity := 0; bKnown := FALSE;
FC_DL_FaultCodeClassify := FALSE;
END_FUNCTION
