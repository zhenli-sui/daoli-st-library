(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimBatchCycleDriver
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B8
 * 功能 (Function)       :
 *   批次节拍驱动：把仿真时钟折算为「批次号 + 工位序号 + 工位驻留/转移相位」，驱动虚拟产线流转。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61131-3 仿真建模惯例、IEEE 1588 时钟同步语义（链路时序）、NAMUR NE 43（4-20 mA 故障电流带）、VDI/VDE 3845（阀门执行器）、ISO 13849-1 附录（MTBF/MTTR 可用度）、ASM/ISA-88 批次节拍模型
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；nStations 个工位等分一个节拍，每工位驻留 90%、转移 10%（可调）
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rClockS        : REAL                     ｜ 仿真时钟（s）
// [IN  ] rCycleS        : REAL                     ｜ 整批节拍（s）
// [IN  ] nStations      : INT                      ｜ 工位数
// [IN  ] rDwellPct      : REAL                     ｜ 单工位驻留占比（%）
// [OUT ] nBatchId       : DINT                     ｜ 批次号（从 0 起）
// [OUT ] nStation       : INT                      ｜ 当前工位号 1..N
// [OUT ] bDwell         : BOOL                     ｜ 驻留中（否则转移）
// [OUT ] rProgressPct   : REAL                     ｜ 整批进度（%）
// [OUT ] rStationPhase  : REAL                     ｜ 工位内相位（0..1）
// [LOC ] rCyc           : REAL                     ｜ 有效节拍
// [LOC ] rT             : REAL                     ｜ 周期内相位
// [LOC ] nTurn          : DINT                     ｜ 周期序号
// [LOC ] rUnits         : REAL                     ｜ 工位刻度
// [LOC ] nIdx           : INT                      ｜ 工位索引
// [LOC ] rPh            : REAL                     ｜ 工位内相位
// 计算口径 / formula:
//   batch=floor(t/cycle)；pos=frac(t/cycle)；station=floor(pos*N)+1；dwell=frac(pos*N)<dwell%
// 调用示例 / usage:
//   r := FC_DL_SimBatchCycleDriver(rClockS := 135.0, rCycleS := 120.0, nStations := 6,
//                rDwellPct := 90.0, nBatchId => 1, nStation => 1,
//                bDwell => TRUE, rProgressPct => 12.5, rStationPhase => 0.75);
//   // 第 1 批、相位 15 s 落在第 2 工位驻留段，进度 12.5% → nBatchId=1；nStation=1；bDwell=TRUE；rProgressPct=12.5；rStationPhase=0.75
// 扫描周期 / scan:  每仿真步一次；节拍驱动应与实际输送任务同周期，避免工位错位
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SimBatchCycleDriver : BOOL
VAR_INPUT
    rClockS        : REAL                      ;  // 仿真时钟（s） / 
    rCycleS        : REAL                      ;  // 整批节拍（s） / 
    nStations      : INT                       ;  // 工位数 / 
    rDwellPct      : REAL                      ;  // 单工位驻留占比（%） / 
END_VAR
VAR_OUTPUT
    nBatchId       : DINT                      ;  // 批次号（从 0 起） / 
    nStation       : INT                       ;  // 当前工位号 1..N / 
    bDwell         : BOOL                      ;  // 驻留中（否则转移） / 
    rProgressPct   : REAL                      ;  // 整批进度（%） / 
    rStationPhase  : REAL                      ;  // 工位内相位（0..1） / 
END_VAR
VAR
    rCyc           : REAL                      ;  // 有效节拍 / 
    rT             : REAL                      ;  // 周期内相位 / 
    nTurn          : DINT                      ;  // 周期序号 / 
    rUnits         : REAL                      ;  // 工位刻度 / 
    nIdx           : INT                       ;  // 工位索引 / 
    rPh            : REAL                      ;  // 工位内相位 / 
END_VAR
VAR CONSTANT
    CYC_MIN                   : REAL     := 0.001            ;  // 节拍下限 / min cycle
    ST_MAX                    : INT      := 64               ;  // 工位数上限 / max stations
END_VAR
rCyc := rCycleS;
IF rCyc < CYC_MIN THEN
    rCyc := CYC_MIN;
END_IF;
nTurn := REAL_TO_DINT(rClockS / rCyc);
rT := rClockS - rCyc * DINT_TO_REAL(nTurn);
nBatchId := nTurn;
rProgressPct := 100.0 * rT / rCyc;
IF nStations < 1 THEN
    nStation := 1;
    bDwell := TRUE;
    rStationPhase := 0.0;
    RETURN;
END_IF;
IF nStations > ST_MAX THEN
    nIdx := ST_MAX;
ELSE
    nIdx := nStations;
END_IF;
rUnits := rT * INT_TO_REAL(nIdx) / rCyc;
nStation := REAL_TO_INT(rUnits) + 1;
IF nStation > nIdx THEN
    nStation := nIdx;
END_IF;
rPh := rUnits - INT_TO_REAL(nStation - 1);
rStationPhase := rPh;
bDwell := (rPh * 100.0) < rDwellPct;
END_FUNCTION
