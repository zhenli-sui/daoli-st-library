(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistLineVoltageDropCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电与变电所（线路压降）
 * 功能 (Function)       :
 *   线路电压降与末端电压校核：按电流、功率因数、电阻与电抗算 ΔU%，
 *   输出末端电压与是否越过 GB 50052 的允许偏差。
 *   长距离小截面的馈线，末端电机启动时电压塌下去，控制回路跟着失压复位——
 *   根源往往就是压降算漏了，把「载流量够」当成了「能带」。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB 50052 供配电系统设计规范
 *                         （用电设备端子电压偏差允许值：电动机 ±5%、照明 +5/-10%）、
 *                         IEC 60364-5-52 附录 G（电压降计算式）、GB/T 12325 电能质量·
 *                         供电电压偏差；公式自实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 三相线路用线电流与线电压；单相照明回路调用时把 rVnomV 取相电压；
 *                         R/X 为整条线路（含往返）的总值，由调用方按截面与长度给；
 *                         功率因数为负载侧值，滞后为正
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula（三相）:
//   dU = sqrt(3) × I × (R×cosφ + X×sinφ)     电压降 [V]
//   dUpct = dU / Vnom × 100
//   Vend  = Vnom - dU
//   判据：dUpct <= rLimitPct → 合格（电动机回路建议 5，照明干线建议 3）
// 调用示例 / usage:
//   bOk := FC_DL_DistLineVoltageDropCalc(rVnomV := 400.0, rLoadA := 120.0,
//           rCosPhi := 0.85, rROhm := 0.09, rXOhm := 0.03, rLimitPct := 5.0,
//           rDropV => rDU, rDropPct => rDP, rVendV => rVe, bOk => bOk);
// 扫描周期 / 5 s（压降随负载变，用于在线越限提示）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DistLineVoltageDropCalc : BOOL
VAR_INPUT
    rVnomV     : REAL;  // 额定电压 [V]（三相取线电压）
    rLoadA     : REAL;  // 负载电流 [A]
    rCosPhi    : REAL;  // 功率因数 0~1
    rROhm      : REAL;  // 线路总电阻 [Ohm]
    rXOhm      : REAL;  // 线路总电抗 [Ohm]
    rLimitPct  : REAL;  // 允许压降 [%]
END_VAR
VAR_OUTPUT
    rDropV     : REAL;  // 电压降 [V]
    rDropPct   : REAL;  // 电压降 [%]
    rVendV     : REAL;  // 末端电压 [V]
    bOk        : BOOL;  // TRUE = 压降在允许范围内
END_VAR
VAR CONSTANT
    DL_S3  : REAL := 1.7320508;
    DL_100 : REAL := 100.0;
    DL_EPS : REAL := 0.0001;
END_VAR
VAR
    rSin : REAL;
    rCp  : REAL;
END_VAR

// 段 1｜预置
rDropV := 0.0;
rDropPct := 0.0;
rVendV := 0.0;
bOk := FALSE;

IF rVnomV > DL_EPS THEN
    // 段 2｜功率因数钳位（>1 或 <0 都是数据错，按边界处理并让压降偏保守）
    rCp := LIMIT(0.0, rCosPhi, 1.0);
    rSin := SQRT(1.0 - rCp * rCp);

    // 段 3｜压降
    rDropV := DL_S3 * ABS(rLoadA) * (rROhm * rCp + rXOhm * rSin);
    rDropPct := rDropV / rVnomV * DL_100;
    rVendV := rVnomV - rDropV;
    bOk := rDropPct <= rLimitPct;
END_IF;

FC_DL_DistLineVoltageDropCalc := bOk;
END_FUNCTION
