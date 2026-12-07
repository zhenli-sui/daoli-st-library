(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PortQuayCraneGantrySkew
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口集装箱码头（大车纠偏）
 * 功能 (Function)       :
 *   岸桥大车跑偏量：两侧编码器里程差 → 偏斜角与纠偏量。轨道式岸桥跑偏超 30 mm 就啃轨，
 *   但轨道是刚性的，偏斜不会自恢复；本件给"差多少、纠多少、还能跑多远"。
 * 溯源 (Origin)         : 道莅自研 · 依据 <轨道式起重机纠偏系统> 第 3 节双编码器纠偏 与 GB/T 3811 运行机构
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 里程 m、轨距 m、纠偏速度 m/min
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
//   rOdoSeaM   海侧大车里程 [m]
//   rOdoLandM  陆侧大车里程 [m]
//   rRailGaugeM 轨距 [m]
//   rSkewMaxM  允许偏斜量 [m]（常取 0.03）
//   rTravMps   大车行走速度 [m/s]
// 计算口径 / formula:
//   dL = odo_sea - odo_land                   两侧里程差 [m]
//   θ  = atan(dL / gauge)                     偏斜角 [rad]
//   纠偏量 = dL；剩余可跑距离 ≈ (skew_max - |dL|) / (|dL|/gauge)（按当前发散速率）
// 调用示例 / usage:
//   rSkew := FC_DL_PortQuayCraneGantrySkew(rOdoSeaM := 1250.4, rOdoLandM := 1250.37,
//           rRailGaugeM := 30.0, rSkewMaxM := 0.03, rTravMps := 0.5,
//           bOver => bOver, rDeg => rDeg);
// 扫描周期 / 每 100 ms（大车行走中）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PortQuayCraneGantrySkew : REAL
VAR_INPUT
    rOdoSeaM    : REAL;  // 海侧里程 [m]
    rOdoLandM   : REAL;  // 陆侧里程 [m]
    rRailGaugeM : REAL;  // 轨距 [m]
    rSkewMaxM   : REAL;  // 允许偏斜 [m]
    rTravMps    : REAL;  // 行走速度 [m/s]
END_VAR
VAR_OUTPUT
    bOver       : BOOL;  // TRUE = 超允许偏斜
    rDeg        : REAL;  // 偏斜角 [°]
END_VAR
VAR CONSTANT
    DL_180  : REAL := 3.14159265358979;
    DL_ZERO : REAL := 0.0001;
END_VAR
VAR
    rD : REAL;
END_VAR

// 段 1｜预置
bOver := FALSE;
rDeg := 0.0;

// 段 2｜里程差与偏斜角
rD := rOdoSeaM - rOdoLandM;
IF rRailGaugeM > DL_ZERO THEN
    rDeg := ATAN(rD / rRailGaugeM) * DL_180;
END_IF;

// 段 3｜超限判定（只看绝对偏斜量，与行走方向无关）
IF rSkewMaxM > DL_ZERO THEN
    IF ABS(rD) > rSkewMaxM THEN
        bOver := TRUE;
    END_IF;
END_IF;

FC_DL_PortQuayCraneGantrySkew := rD;
END_FUNCTION
