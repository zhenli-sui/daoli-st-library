(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PortShorePowerTransfer
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口集装箱码头（岸电并网转移）
 * 功能 (Function)       :
 *   岸电并网负荷转移判定：同期三条件（压差/频差/相角差）+ 功率爬坡速率。
 *   船电转岸电时若相角差 10° 就合闸，冲击电流会把变频器打穿；现场常见"看着电压一样就合"。
 * 溯源 (Origin)         : 道莅自研 · 依据 <船舶岸电系统技术规范> 第 5 节同期并网 与 GB/T 25316 岸电连接
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 电压 V、频率 Hz、相角 °、功率 kW、时间 s
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
//   rVship / rVshore    船侧/岸侧线电压 [V]
//   rFship / rFshore    船侧/岸侧频率 [Hz]
//   rPhaseDeg           相角差 [°]
//   rPloadKw            当前负荷 [kW]
//   rRampKwPerS         岸电侧允许爬坡 [kW/s]
// 计算口径 / formula:
//   压差  |dV|/V_shore × 100 <= 5 %
//   频差  |dF| <= 0.2 Hz
//   相角  |dφ| <= 5 °
//   爬坡  转移时长 = P / ramp，>60 s 判"慢转"，需分段合闸
// 调用示例 / usage:
//   bOk := FC_DL_PortShorePowerTransfer(rVship := 396.0, rVshore := 400.0, rFship := 50.02,
//           rFshore := 50.00, rPhaseDeg := 3.0, rPloadKw := 800.0, rRampKwPerS := 200.0,
//           rTransferS => rT, bSlowRamp => bSlow);
// 扫描周期 / 每 100 ms（合闸前窗口内连续判）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PortShorePowerTransfer : BOOL
VAR_INPUT
    rVship      : REAL;  // 船侧电压 [V]
    rVshore     : REAL;  // 岸侧电压 [V]
    rFship      : REAL;  // 船侧频率 [Hz]
    rFshore     : REAL;  // 岸侧频率 [Hz]
    rPhaseDeg   : REAL;  // 相角差 [°]
    rPloadKw    : REAL;  // 负荷 [kW]
    rRampKwPerS : REAL;  // 允许爬坡 [kW/s]
END_VAR
VAR_OUTPUT
    rTransferS  : REAL;  // 预计转移时长 [s]
    bSlowRamp   : BOOL;  // TRUE = 需分段合闸
END_VAR
VAR CONSTANT
    DL_100  : REAL := 100.0;
    DL_5    : REAL := 5.0;
    DL_0P2  : REAL := 0.2;
    DL_60   : REAL := 60.0;
    DL_ZERO : REAL := 0.0001;
END_VAR
VAR
    bV : BOOL;
    bF : BOOL;
    bP : BOOL;
END_VAR

// 段 1｜预置
rTransferS := 0.0;
bSlowRamp := FALSE;
bV := FALSE;
bF := FALSE;
bP := FALSE;

// 段 2｜三条件
IF rVshore > DL_ZERO THEN
    bV := ABS(rVship - rVshore) / rVshore * DL_100 <= DL_5;
END_IF;
bF := ABS(rFship - rFshore) <= DL_0P2;
bP := ABS(rPhaseDeg) <= DL_5;

// 段 3｜爬坡与时长
IF rRampKwPerS > DL_ZERO THEN
    rTransferS := rPloadKw / rRampKwPerS;
    IF rTransferS > DL_60 THEN
        bSlowRamp := TRUE;
    END_IF;
END_IF;

FC_DL_PortShorePowerTransfer := bV AND bF AND bP AND (NOT bSlowRamp);
END_FUNCTION
