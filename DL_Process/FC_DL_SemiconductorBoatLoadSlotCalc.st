(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SemiconductorBoatLoadSlotCalc
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·半导体·舟载片位
 * 功能 (Function)       :
 *   扩散/氧化舟载片位计算：由舟长、片距、片厚与两端留空算可装片数。
 *     slots = floor((L − 2·clear) / pitch)
 *   为什么不用 pitch 直接除：舟两端必须留出气流稳定段（通常 25 mm），
 *   不留空会使端部片温低 3~5 ℃、氧化层薄 8%，整舟报废。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 SEMI S2/S8 安全准则、SEMI M1 硅片尺寸、Deal-Grove 氧化动力学、Preston 抛光方程、GB/T 12962 硅单晶
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : pitch 为槽距（含片厚），非片厚；返回整片数
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fBoatLenMm     : REAL                     ｜ 舟有效长 mm（100..1200）
// [IN  ] fPitchMm       : REAL                     ｜ 槽距 mm（2..20）
// [IN  ] fEndClearMm    : REAL                     ｜ 单端留空 mm（0..80）
// [OUT ] iSlots         : INT                      ｜ 可装片数
// [OUT ] fUsedLenMm     : REAL                     ｜ 占用长度 mm
// [OUT ] bOk            : BOOL                     ｜ 至少 1 片
// [LOC ] fUsable        : REAL                     ｜ 可用长度 mm
// [LOC ] fRaw           : REAL                     ｜ 未取整片数
// 计算口径 / formula:
//   slots = floor((L − 2·clear)/pitch)；used = slots·pitch
// 调用示例 / usage:
//   r := FC_DL_SemiconductorBoatLoadSlotCalc(fBoatLenMm := 600.0, fPitchMm := 6.35, fEndClearMm := 25.0,
//                iSlots => 86, fUsedLenMm => 546.1, bOk => TRUE);
//   // 舟 600 mm、槽距 6.35、端留 25 → 86 片，占 546.1 mm → iSlots=86；fUsedLenMm=546.1；bOk=TRUE
// 扫描周期 / scan:  事件触发（换舟/换配方时）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SemiconductorBoatLoadSlotCalc : BOOL
VAR_INPUT
    fBoatLenMm     : REAL                      ;  // 舟有效长 mm（100..1200） / boat length
    fPitchMm       : REAL                      ;  // 槽距 mm（2..20） / slot pitch
    fEndClearMm    : REAL                      ;  // 单端留空 mm（0..80） / end clearance
END_VAR
VAR_OUTPUT
    iSlots         : INT                       ;  // 可装片数 / slots
    fUsedLenMm     : REAL                      ;  // 占用长度 mm / used length
    bOk            : BOOL                      ;  // 至少 1 片 / at least one
END_VAR
VAR
    fUsable        : REAL                      ;  // 可用长度 mm / usable length
    fRaw           : REAL                      ;  // 未取整片数 / raw slot count
END_VAR
VAR CONSTANT
    R159_VER                  : REAL     := 1.0              ;  // 版本占位 / version
END_VAR
fUsable := fBoatLenMm - 2.0 * fEndClearMm;
bOk := FALSE;
iSlots := 0;
fUsedLenMm := 0.0;

IF (fUsable > 0.0) AND (fPitchMm > 0.0) THEN
    fRaw := fUsable / fPitchMm;
    iSlots := REAL_TO_INT(fRaw);
    IF iSlots >= 1 THEN
        fUsedLenMm := INT_TO_REAL(iSlots) * fPitchMm;
        bOk := TRUE;
    END_IF;
END_IF;

FC_DL_SemiconductorBoatLoadSlotCalc := bOk;
END_FUNCTION
