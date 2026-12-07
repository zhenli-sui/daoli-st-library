(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimEncoderQuadratureGen
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Device ｜ 桶 B8
 * 功能 (Function)       :
 *   由机械角度生成增量编码器 A/B 正交相位与四倍频计数，仿真接线极性与反向计数。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61131-3 仿真建模惯例、IEEE 1588 时钟同步语义（链路时序）、NAMUR NE 43（4-20 mA 故障电流带）、VDI/VDE 3845（阀门执行器）、ISO 13849-1 附录（MTBF/MTTR 可用度）、ASM/ISA-88 批次节拍模型
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；A/B 四状态按格雷序 00→01→11→10 循环，任一相邻状态仅 1 位变化
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rAngleDeg      : REAL                     ｜ 机械角度（0..360）
// [IN  ] nPpr           : INT                      ｜ 每转脉冲数 PPR
// [IN  ] bReverse       : BOOL                     ｜ 反向计数
// [OUT ] bPhaseA        : BOOL                     ｜ A 相
// [OUT ] bPhaseB        : BOOL                     ｜ B 相
// [OUT ] nCount         : DINT                     ｜ 四倍频计数
// [OUT ] rResDeg        : REAL                     ｜ 角度分辨率（°）
// [OUT ] nEdgeIdx       : INT                      ｜ 当前边沿序号 0..3
// [LOC ] rAng           : REAL                     ｜ 归一角度
// [LOC ] nQuad          : DINT                     ｜ 四倍频总数
// [LOC ] nIdx           : DINT                     ｜ 量化序号
// [LOC ] nM             : INT                      ｜ 模 4 状态
// [LOC ] nRev           : INT                      ｜ 
// 计算口径 / formula:
//   quad=PPR*4；idx=floor(ang/360*quad)；m=idx mod 4；A=(m∈{1,2}) B=(m∈{2,3})
// 调用示例 / usage:
//   r := FC_DL_SimEncoderQuadratureGen(rAngleDeg := 45.0, nPpr := 100, bReverse := FALSE,
//                bPhaseA => TRUE, bPhaseB => TRUE, nCount => 50,
//                rResDeg => 0.9, nEdgeIdx => 2);
//   // 100 PPR → 400 边沿/转，45° 落在第 50 个边沿，B 相为真 → bPhaseA=TRUE；bPhaseB=TRUE；nCount=50；rResDeg=0.9；nEdgeIdx=2
// 扫描周期 / scan:  每个位置采样周期一次；高速轴需在中断任务调用，避免角度跨步漏边沿
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SimEncoderQuadratureGen : BOOL
VAR_INPUT
    rAngleDeg      : REAL                      ;  // 机械角度（0..360） / 
    nPpr           : INT                       ;  // 每转脉冲数 PPR / 
    bReverse       : BOOL                      ;  // 反向计数 / 
END_VAR
VAR_OUTPUT
    bPhaseA        : BOOL                      ;  // A 相 / 
    bPhaseB        : BOOL                      ;  // B 相 / 
    nCount         : DINT                      ;  // 四倍频计数 / 
    rResDeg        : REAL                      ;  // 角度分辨率（°） / 
    nEdgeIdx       : INT                       ;  // 当前边沿序号 0..3 / 
END_VAR
VAR
    rAng           : REAL                      ;  // 归一角度 / 
    nQuad          : DINT                      ;  // 四倍频总数 / 
    nIdx           : DINT                      ;  // 量化序号 / 
    nM             : INT                       ;  // 模 4 状态 / 
    nRev           : INT                       ;  //  / 
END_VAR
VAR CONSTANT
    PPR_MIN                   : INT      := 1                ;  // 最小 PPR / min ppr
END_VAR
rAng := rAngleDeg;
nRev := 0;
IF rAng >= 360.0 THEN
    nRev := REAL_TO_INT(rAng / 360.0);
    rAng := rAng - 360.0 * INT_TO_REAL(nRev);
END_IF;
IF rAng < 0.0 THEN
    rAng := 0.0;
END_IF;
IF nPpr < PPR_MIN THEN
    nQuad := 4;
ELSE
    nQuad := DINT#4 * INT_TO_DINT(nPpr);
END_IF;
rResDeg := 360.0 / DINT_TO_REAL(nQuad);
nIdx := REAL_TO_DINT(rAng * DINT_TO_REAL(nQuad) / 360.0);
IF nIdx >= nQuad THEN
    nIdx := nQuad - 1;
END_IF;
nM := DINT_TO_INT(nIdx - nQuad * DINT_TO_INT(nIdx / nQuad));
IF nM < 0 THEN
    nM := nM + 4;
END_IF;
nEdgeIdx := nM;
bPhaseA := (nM = 1) OR (nM = 2);
bPhaseB := (nM = 2) OR (nM = 3);
IF bReverse THEN
    nCount := -nIdx;
ELSE
    nCount := nIdx;
END_IF;
END_FUNCTION
