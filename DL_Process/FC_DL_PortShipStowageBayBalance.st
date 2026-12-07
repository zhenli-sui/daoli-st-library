(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PortShipStowageBayBalance
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口集装箱码头（配载贝位平衡）
 * 功能 (Function)       :
 *   船舶配载贝位弯矩平衡：按每个贝位的重量与到船中距离算纵向弯矩差，给出左右/前后不平衡力矩。
 *   配载软件会算，但很贵；支线船和驳船经常手工配——手工漏算弯矩，轻则横倾，重则断舱。
 * 溯源 (Origin)         : 道莅自研 · 依据 <船舶配载基本原则> 第 3 节弯矩与稳性 与 <集装箱船配载手册> 贝位力矩
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 重量 t、距离 m；输出不平衡力矩 t·m 与相对允许值的占比
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
//   anWeightT      ARRAY[1..12] 各贝位重量 [t]
//   arDistM        ARRAY[1..12] 各贝位到船中距离 [m]（船首为正）
//   nBayCount      有效贝位数
//   rAllowTM       允许弯矩偏差 [t·m]（由稳性计算书给定）
// 计算口径 / formula:
//   M = Σ(w_i × d_i) / Σw_i                     加权重心偏移 [m]
//   M_sum = Σ(w_i × d_i)                        合力矩 [t·m]
//   偏差率 = |M| / allow × 100（重心偏移不得超过允许弯矩折算值）
// 调用示例 / usage:
//   rPct := FC_DL_PortShipStowageBayBalance(anWeightT := aW, arDistM := aD, nBayCount := 10,
//           rAllowTM := 12000.0, rCgOffM => rCg, bOver => bOver);
// 扫描周期 / 按需（配载方案确认前）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PortShipStowageBayBalance : REAL
VAR_INPUT
    anWeightT  : ARRAY[1..12] OF REAL;  // 贝位重量 [t]
    arDistM    : ARRAY[1..12] OF REAL;  // 距船中 [m]
    nBayCount  : INT;                    // 有效贝位数
    rAllowTM   : REAL;                   // 允许弯矩偏差 [t·m]
END_VAR
VAR_OUTPUT
    rCgOffM    : REAL;                   // 重心偏移 [m]
    bOver      : BOOL;                   // TRUE = 超允许弯矩
END_VAR
VAR CONSTANT
    DL_100  : REAL := 100.0;
    DL_ZERO : REAL := 0.0001;
END_VAR
VAR
    i    : INT;
    rW   : REAL;
    rM   : REAL;
    rPct : REAL;
END_VAR

// 段 1｜预置
rCgOffM := 0.0;
bOver := FALSE;
rW := 0.0;
rM := 0.0;
rPct := 0.0;

// 段 2｜求和（只算有效贝位，超范围索引防越界）
FOR i := 1 TO 12 DO
    IF (i <= nBayCount) AND (anWeightT[i] > 0.0) THEN
        rW := rW + anWeightT[i];
        rM := rM + anWeightT[i] * arDistM[i];
    END_IF;
END_FOR;

// 段 3｜重心偏移与偏差率
IF rW > DL_ZERO THEN
    rCgOffM := rM / rW;
END_IF;
IF rAllowTM > DL_ZERO THEN
    rPct := ABS(rM) / rAllowTM * DL_100;
    IF ABS(rM) > rAllowTM THEN
        bOver := TRUE;
    END_IF;
END_IF;

FC_DL_PortShipStowageBayBalance := rPct;
END_FUNCTION
