(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EcatDcOffsetFrameCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Algo ｜ 桶 B4 通信·协议·数据格式（工业以太网与现场总线帧层）
 * 功能 (Function)       :
 *   EtherCAT 分布式时钟（DC）传播延迟与初始偏移计算。
 *     四点时间戳法：主站记录 t1（发出）与 t4（收到），从站记录 t2（收到）、t3（发出），
 *       传播延迟 t_prop = [ (t4 − t1) − (t3 − t2) ] / 2
 *       时钟偏移 offset = refClock − slaveClock − t_prop
 *     为什么除以 2：往返路径与从站处理时间混在一起，只有一半是单向线缆延迟；
 *     不除会让 100 m 线缆的延迟被算成两倍，多轴同步误差直接翻倍。
 *     合理性判据：t_prop 应在 0 ~ 5000 ns（约 1 km 线缆上限），超出即时间戳打错（常见为 ns/µs 混用）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61158 / IEC 61784 系列现场总线类型定义（Type 12 EtherCAT、Type 10 PROFINET、Type 3 PROFIBUS DP、Type 16 Sercos III、CPF 8 CC-Link）与 ETG.1000、PI 规范、CLPA 规范公开字段定义；只取规范常数与字段位宽，不复制第三方实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 四个时间戳单位 ns；从站/参考时钟读数 ns；输出 ns
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fT1Ns          : REAL                   ｜ 主站发出时间戳 ns
// [IN  ] fT4Ns          : REAL                   ｜ 主站收到时间戳 ns
// [IN  ] fT2Ns          : REAL                   ｜ 从站收到时间戳 ns
// [IN  ] fT3Ns          : REAL                   ｜ 从站发出时间戳 ns
// [IN  ] fRefClockNs    : REAL                   ｜ 参考时钟当前值 ns
// [IN  ] fSlaveClockNs  : REAL                   ｜ 从站时钟当前值 ns
// [OUT ] fPropNs        : REAL                   ｜ 单向传播延迟 ns
// [OUT ] fOffsetNs      : REAL                   ｜ 时钟偏移 ns
// [OUT ] bPlausible     : BOOL                   ｜ 延迟落在 0..5000 ns
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// [LOC ] fRoundTrip     : REAL                   ｜ 往返时间 ns
// [LOC ] fDwell         : REAL                   ｜ 从站停留时间 ns
// 计算口径 / formula: prop = ((t4−t1) − (t3−t2))/2 ；offset = ref − slave − prop
// 调用示例 / usage:
//   bV := FC_DL_EcatDcOffsetFrameCalc(fT1Ns := 0.0, fT4Ns := 1400.0, fT2Ns := 300.0,
//             fT3Ns := 1100.0, fRefClockNs := 5000000.0, fSlaveClockNs := 4999700.0,
//             fPropNs => fP, fOffsetNs => fO, bPlausible => bPl, bOk => bOk);
//     // 往返 1400，处理 800 → 传播 300 ns；偏移 5000000−4999700−300 = 0
// 扫描周期 / scan:  拓扑建立时一次，运行中按 10 s 周期复算；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EcatDcOffsetFrameCalc : BOOL
VAR_INPUT
    fT1Ns          : REAL                  ;  // 主站发出时间戳 ns / Master send timestamp
    fT4Ns          : REAL                  ;  // 主站收到时间戳 ns / Master receive timestamp
    fT2Ns          : REAL                  ;  // 从站收到时间戳 ns / Slave receive timestamp
    fT3Ns          : REAL                  ;  // 从站发出时间戳 ns / Slave send timestamp
    fRefClockNs    : REAL                  ;  // 参考时钟当前值 ns / Reference clock reading
    fSlaveClockNs  : REAL                  ;  // 从站时钟当前值 ns / Slave clock reading
END_VAR
VAR_OUTPUT
    fPropNs        : REAL                  ;  // 单向传播延迟 ns / One-way propagation delay
    fOffsetNs      : REAL                  ;  // 时钟偏移 ns / Clock offset
    bPlausible     : BOOL                  ;  // 延迟落在 0..5000 ns / Delay within the plausible band
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fRoundTrip     : REAL                  ;  // 往返时间 ns / Round trip time
    fDwell         : REAL                  ;  // 从站停留时间 ns / Slave dwell time
END_VAR
VAR CONSTANT
    DL_PROP_MAX          : REAL       := 5000.0        ;  // 传播延迟上界 ns / Propagation delay upper bound
    DL_PROP_MIN          : REAL       := 0.0           ;  // 传播延迟下界 ns / Propagation delay lower bound
END_VAR

(* 段 0：出口预置 *)
FC_DL_EcatDcOffsetFrameCalc := FALSE;
bOk := FALSE; bPlausible := FALSE;
fPropNs := 0.0; fOffsetNs := 0.0;
fRoundTrip := 0.0; fDwell := 0.0;

(* 段 1：全域闸（时间戳必须非负且有序，倒序说明时钟未同步就取了数） *)
IF (fT1Ns < 0.0) OR (fT4Ns < 0.0) THEN RETURN; END_IF;                 // 主站时间戳为负 / Negative master stamp
IF (fT2Ns < 0.0) OR (fT3Ns < 0.0) THEN RETURN; END_IF;                 // 从站时间戳为负 / Negative slave stamp
IF fT4Ns <= fT1Ns THEN RETURN; END_IF;                                 // 往返非正 / Non-positive round trip
IF fT3Ns < fT2Ns THEN RETURN; END_IF;                                  // 停留时间为负 / Negative dwell

(* 段 2：计算（常量 2.0 作除数，结构性不除零） *)
fRoundTrip := fT4Ns - fT1Ns;                                           // 往返时间 / Round trip
fDwell := fT3Ns - fT2Ns;                                               // 从站停留 / Slave dwell
fPropNs := (fRoundTrip - fDwell) / 2.0;                                // 单向延迟 / One-way delay
fOffsetNs := fRefClockNs - fSlaveClockNs - fPropNs;                     // 时钟偏移 / Clock offset
bPlausible := (fPropNs >= DL_PROP_MIN) AND (fPropNs <= DL_PROP_MAX);   // 合理性判据 / Plausibility
bOk := TRUE;
FC_DL_EcatDcOffsetFrameCalc := bOk;

END_FUNCTION
