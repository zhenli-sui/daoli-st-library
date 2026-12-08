(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Ptp1588FrameTimestampCalc
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   PTP（IEEE 1588）时间戳修正量合成。
 *   将 64 位修正域高低字合并为纳秒，叠加驻留时间与速率比修正，
 *   输出本跳修正后的偏移，供从钟伺服使用。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 1588-2008 同步报文 correctionField 累加与 residence time 补偿机制
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 修正低/高字 0..65535；驻留 0..100000000 ns；速率比 ±200 ppm
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] nCorrLo           : INT ｜ 修正域低 16 位
// [IN] nCorrHi           : INT ｜ 修正域高 16 位（纳秒高位）
// [IN] nResidenceNs      : INT ｜ 本跳驻留 ns
// [IN] rRatePpm          : REAL ｜ 速率比 ppm
// [OUT] rCorrTotalNs      : REAL ｜ 累计修正 ns
// [OUT] rOffsetNs         : REAL ｜ 速率比修正后偏移 ns
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: corr=(hi*65536+lo)；total=corr+resid；offset=total*(1+ppm/1e6)
// 调用示例 / usage:
//   bOk := FC_DL_Ptp1588FrameTimestampCalc(nLo, nHi, 2500, -12.5, rTot, rOff);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Ptp1588FrameTimestampCalc : BOOL
VAR_INPUT
        nCorrLo      : INT  ;  // 修正低 16 位
        nCorrHi      : INT  ;  // 修正高 16 位
        nResidenceNs : INT  ;  // 驻留时间 ns
        rRatePpm     : REAL ;  // 速率比 ppm

END_VAR
VAR_OUTPUT
        rCorrTotalNs : REAL ;  // 累计修正 ns
        rOffsetNs    : REAL ;  // 修正后偏移 ns
        bOk          : BOOL ;  // 参数合法

END_VAR
VAR
        rCorr   : REAL ;  // 修正域 ns
        rRateK  : REAL ;  // 速率系数
END_VAR
        rCorrTotalNs := 0.0;
        rOffsetNs := 0.0;
        bOk := FALSE;
        IF (nCorrLo < 0) OR (nCorrLo > 65535) THEN
            RETURN;
        END_IF;
        IF (nCorrHi < 0) OR (nCorrHi > 65535) THEN
            RETURN;
        END_IF;
        IF (nResidenceNs < 0) OR (nResidenceNs > 1000000000) THEN
            RETURN;
        END_IF;
        IF (rRatePpm < -200.0) OR (rRatePpm > 200.0) THEN
            RETURN;
        END_IF;
        (* 修正域为 64 位纳秒，这里按高字 65536 纳秒进位合成 *)
        rCorr := INT_TO_REAL(nCorrHi) * 65536.0 + INT_TO_REAL(nCorrLo);
        rCorrTotalNs := rCorr + INT_TO_REAL(nResidenceNs);
        (* 速率比修正：ppm 为百万分之一 *)
        rRateK := 1.0 + rRatePpm / 1000000.0;
        rOffsetNs := rCorrTotalNs * rRateK;
        bOk := TRUE;
        FC_DL_Ptp1588FrameTimestampCalc := bOk;
END_FUNCTION
