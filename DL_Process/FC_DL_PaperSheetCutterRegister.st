(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperSheetCutterRegister
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸深加工
 * 功能 (Function)       :
 *   切纸机定长误差与切点相位补偿：
 *      定长误差 = 实测切长 − 目标切长；相位补偿角 = 360 × 标记偏移 / 刀辊周长；速比修正 = 目标/实测。
 *      为什么相位与速比要分开：速比修的是"每刀长度"，相位修的是"刀落在印刷标记的哪里"，
 *      只调速比会让切点整体漂移、只调相位会让长度误差累积，二者必须双通道。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 TAPPI TIP 0404 系列（纸机湿部与施胶压榨）、TAPPI T 402/T 411（定量与横向定量分布）、TAPPI T 261（纸机白水系统）、Sunds/Valmet 纸机手册真空系统与刮刀章节、GB/T 451.2 定量测定；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 长度 mm、刀辊周长 mm、标记偏移 mm（正=标记超前刀位）
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fTargetLenMm   : REAL                       ｜ 目标切长 mm
// [IN  ] fMeasLenMm     : REAL                       ｜ 实测切长 mm
// [IN  ] fCutCircMm     : REAL                       ｜ 刀辊周长 mm
// [IN  ] fOffsetMm      : REAL                       ｜ 印刷标记相对刀位偏移 mm
// [OUT ] fLenErrMm      : REAL                       ｜ 定长误差 mm
// [OUT ] fPhaseDeg      : REAL                       ｜ 相位补偿角 °
// [OUT ] fRatio         : REAL                       ｜ 速比修正系数
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] fHalfCirc      : REAL                       ｜ 半周长 mm（偏移限幅用）
// 计算口径 / formula: e=Lm−Lt；φ=360·off/C；k=Lt/Lm
// 调用示例 / usage:
//   bV := FC_DL_PaperSheetCutterRegister(fTargetLenMm := 1000.0, fMeasLenMm := 1002.0,
//                 fCutCircMm := 1256.0, fOffsetMm := 2.0,
//                 fLenErrMm => fE, fPhaseDeg => fP, fRatio => fK, bOk => bOk);
//         // 定长误差 +2 mm；相位 +0.573°；速比 0.998
// 扫描周期 / scan:  工艺参数变更或换卷/换辊时一次；纯函数无状态，可放 100 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PaperSheetCutterRegister : BOOL
VAR_INPUT
    fTargetLenMm   : REAL                      ;  // 目标切长 mm / Target sheet length
    fMeasLenMm     : REAL                      ;  // 实测切长 mm / Measured sheet length
    fCutCircMm     : REAL                      ;  // 刀辊周长 mm / Knife drum circumference
    fOffsetMm      : REAL                      ;  // 印刷标记相对刀位偏移 mm / Mark offset in millimetres
END_VAR
VAR_OUTPUT
    fLenErrMm      : REAL                      ;  // 定长误差 mm / Length error
    fPhaseDeg      : REAL                      ;  // 相位补偿角 ° / Phase correction
    fRatio         : REAL                      ;  // 速比修正系数 / Speed ratio correction
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fHalfCirc      : REAL                      ;  // 半周长 mm（偏移限幅用） / Half circumference for offset clamping
END_VAR
VAR CONSTANT
    DL_SC_DEG_FULL       : REAL       := 360.0         ;  // 整周角度 ° / Full turn in degrees
END_VAR

(* 段 0：出口预置 *)
FC_DL_PaperSheetCutterRegister := FALSE;
bOk := FALSE;
fLenErrMm := 0.0; fPhaseDeg := 0.0; fRatio := 1.0;

(* 段 1：全域闸 *)
IF (fTargetLenMm < 200.0) OR (fTargetLenMm > 3000.0) THEN RETURN; END_IF;  // 切长越界 / Length out of range
IF (fMeasLenMm < 100.0) OR (fMeasLenMm > 3200.0) THEN RETURN; END_IF;      // 实测越界 / Measurement out of range
IF (fCutCircMm < 200.0) OR (fCutCircMm > 3000.0) THEN RETURN; END_IF;      // 周长越界 / Circumference out of range
IF (fMeasLenMm <= 0.0) THEN RETURN; END_IF;                               // 防除零 / Division guard
IF (ABS(fOffsetMm) > fCutCircMm / 2.0) THEN RETURN; END_IF;               // 偏移超半周（相位歧义）/ Ambiguous phase

(* 段 2：误差与补偿 *)
fLenErrMm := fMeasLenMm - fTargetLenMm;
fPhaseDeg := DL_SC_DEG_FULL * fOffsetMm / fCutCircMm;
fRatio := fTargetLenMm / fMeasLenMm;

bOk := TRUE;
FC_DL_PaperSheetCutterRegister := bOk;

END_FUNCTION
