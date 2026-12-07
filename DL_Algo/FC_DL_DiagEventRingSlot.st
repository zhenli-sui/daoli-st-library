(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagEventRingSlot
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警诊断·事件环形记录
 * 功能 (Function)       :
 *   事件环形记录的槽位推进：给定容量、当前头指针与本次写入条数，算出新头指针、
 *      实际写入数与被覆盖的旧记录数；一次写入跨越末尾时置 bWrapped。
 *      为什么要在控制器里算覆盖数：事件环一旦覆盖，历史追溯就断档，
 *      维护报告必须能说出"这一段被覆盖了 N 条"，否则等于无记录。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 62682 第 11 节事件记录、ISA-18.2 附录 C 历史记录完整度、环形缓冲经典算法（head=mod(cap)）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT
 * 接口约定 (Contract)   : 输入容量、头指针、本次写入条数，输出新头指针、写入数、覆盖数、是否回卷
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nCapacity      : INT      ｜ 环形容量 条
// [IN  ] nHead          : INT      ｜ 当前头指针
// [IN  ] nNewCount      : INT      ｜ 写入条数
// [OUT ] nNewHead       : INT      ｜ 新头指针
// [OUT ] nWritten       : INT      ｜ 写入条数
// [OUT ] nOverwritten   : INT      ｜ 覆盖条数
// [OUT ] bWrapped       : BOOL     ｜ 跨越末尾
// [OUT ] bOk            : BOOL     ｜ 输入有效
// [LOC ] nTot           : INT      ｜ head+n 中间量
// [LOC ] nOver          : INT      ｜ 覆盖中间量
// 计算口径 / formula:
//   head' = (head + n) mod cap；覆盖 = min(cap, max(0, head + n − cap))
// 调用示例 / usage:
//   bV := FC_DL_DiagEventRingSlot(nCapacity := 1000, nHead := 950, nNewCount := 120,
//                 nNewHead => 70, nWritten => 120, nOverwritten => 70,
//                 bWrapped => TRUE, bOk => TRUE);
//         // 950+120 越过 1000：新头 70，覆盖 70 条，回卷：nNewHead=70；nWritten=120；nOverwritten=70；bWrapped=TRUE；bOk=TRUE
// 扫描周期 / scan:  每批事件写入后调用一次（通常 100 ms~1 s）；槽位寻址由调用方按 head' 反推
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagEventRingSlot : BOOL
VAR_INPUT
    nCapacity      : INT                     ;  // 环形容量 条 / Ring capacity
    nHead          : INT                     ;  // 当前头指针 / Head index
    nNewCount      : INT                     ;  // 写入条数 / New records
END_VAR
VAR_OUTPUT
    nNewHead       : INT                     ;  // 新头指针 / New head
    nWritten       : INT                     ;  // 写入条数 / Written
    nOverwritten   : INT                     ;  // 覆盖条数 / Overwritten
    bWrapped       : BOOL                    ;  // 跨越末尾 / Wrapped
    bOk            : BOOL                    ;  // 输入有效 / Valid
END_VAR
VAR
    nTot           : INT                     ;  // head+n 中间量 / Sum scratch
    nOver          : INT                     ;  // 覆盖中间量 / Overwrite scratch
END_VAR
VAR CONSTANT
    DL_B5_RING_MAX            : INT      := 4096             ;  // 环形容量上限 / Ring cap
END_VAR
(* 段 0：出口预置 *)
FC_DL_DiagEventRingSlot := FALSE;
nNewHead := 0; nWritten := 0; nOverwritten := 0; bWrapped := FALSE; bOk := FALSE;

(* 段 1：域闸（容量 0 时禁止取模） *)
IF (nCapacity <= 0) OR (nCapacity > DL_B5_RING_MAX) THEN RETURN; END_IF;
IF (nHead < 0) OR (nHead >= nCapacity) THEN RETURN; END_IF;
IF (nNewCount < 0) OR (nNewCount > DL_B5_RING_MAX) THEN RETURN; END_IF;

(* 段 2：推进与覆盖计数 *)
nTot := nHead + nNewCount;
nNewHead := nTot MOD nCapacity;
nOver := nTot - nCapacity;
IF nOver < 0 THEN nOver := 0; END_IF;
IF nOver > nCapacity THEN nOver := nCapacity; END_IF;
nOverwritten := nOver;
nWritten := nNewCount;
bWrapped := nTot > nCapacity;
bOk := TRUE;

FC_DL_DiagEventRingSlot := bWrapped;
END_FUNCTION
