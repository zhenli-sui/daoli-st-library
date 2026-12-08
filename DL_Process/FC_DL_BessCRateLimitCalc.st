(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BessCRateLimitCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   储能系统充放电倍率限值计算（温度降额 + SOC 窗口 + 功率上限三重约束）。
 *   实际可用倍率取三者最小值：温度降额系数、SOC 边界限制、PCS 额定功率。
 *   低温（<5℃）与高温（>45℃）都要降额，锂电在 0℃ 以下禁止充电。
 *   输出可用倍率与限制来源编号，便于运行人员知道该先解决哪个约束。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据锂离子电池温度-SOC-倍率三维运行边界惯例与 PCS 额定功率约束
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 温度 −20..60℃；SOC 0..100 %；额定功率 1..10000 kW；容量 1..100000 kWh
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rTempC             : REAL   ｜ 电池温度 ℃
// [IN  ] rSocPct            : REAL   ｜ 当前 SOC %
// [IN  ] rRatedPowerKw      : REAL   ｜ PCS 额定功率 kW
// [IN  ] rCapacityKwh       : REAL   ｜ 系统容量 kWh
// [OUT ] rCRate             : REAL   ｜ 允许倍率 C
// [OUT ] rPowerKw           : REAL   ｜ 允许功率 kW
// [OUT ] nLimitBy           : INT    ｜ 1 温度/2 SOC/3 额定功率
// [OUT ] bOk                : BOOL   ｜ 参数合法
// 计算口径 / formula: C = min(derate, soc_factor, rated/capacity)
// 调用示例 / usage:
//   bOk := FC_DL_BessCRateLimitCalc(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每批次/每工单调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BessCRateLimitCalc : BOOL
VAR_INPUT
    rTempC         : REAL   ;  // 电池温度 ℃
    rSocPct        : REAL   ;  // 当前 SOC %
    rRatedPowerKw  : REAL   ;  // PCS 额定功率 kW
    rCapacityKwh   : REAL   ;  // 系统容量 kWh

END_VAR
VAR_OUTPUT
    rCRate         : REAL   ;  // 允许倍率 C
    rPowerKw       : REAL   ;  // 允许功率 kW
    nLimitBy       : INT    ;  // 1 温度/2 SOC/3 额定功率
    bOk            : BOOL   ;  // 参数合法

END_VAR
VAR
    rDerate        : REAL   ;  // 温度降额系数
    rByPower       : REAL   ;  // 功率约束倍率
END_VAR
VAR CONSTANT
    DL_T_LO              : REAL   := 0.0        ;  // 低温禁充点 ℃
    DL_T_COLD            : REAL   := 5.0        ;  // 低温降额点 ℃
    DL_T_HOT             : REAL   := 45.0       ;  // 高温降额点 ℃
    DL_DERATE_COLD       : REAL   := 0.5        ;  // 低温降额系数
    DL_DERATE_HOT        : REAL   := 0.7        ;  // 高温降额系数
    DL_SOC_LO            : REAL   := 10.0       ;  // 放电下限 %
    DL_SOC_HI            : REAL   := 90.0       ;  // 充电上限 %
    DL_SOC_DERATE        : REAL   := 0.3        ;  // SOC 边界降额系数

END_VAR
    bOk := FALSE;
    rCRate := 0.0;
    rPowerKw := 0.0;
    nLimitBy := 3;

    IF (rTempC < -20.0) OR (rTempC > 60.0) THEN
        RETURN;
    END_IF;
    IF (rSocPct < 0.0) OR (rSocPct > 100.0) THEN
        RETURN;
    END_IF;
    IF (rRatedPowerKw <= 0.0) OR (rCapacityKwh <= 0.0) THEN
        RETURN;
    END_IF;

    // 温度降额：0℃ 以下直接禁充（倍率 0），5℃ 以下半额，45℃ 以上七折
    IF rTempC < DL_T_LO THEN
        rDerate := 0.0;
    ELSIF rTempC < DL_T_COLD THEN
        rDerate := DL_DERATE_COLD;
    ELSIF rTempC > DL_T_HOT THEN
        rDerate := DL_DERATE_HOT;
    ELSE
        rDerate := 1.0;
    END_IF;

    // 额定功率折算为倍率
    rByPower := rRatedPowerKw / rCapacityKwh;
    rCRate := rByPower;
    nLimitBy := 3;

    // 温度约束更严时改判温度
    IF rDerate < rCRate THEN
        rCRate := rDerate;
        nLimitBy := 1;
    END_IF;

    // SOC 贴近边界时进一步降额，防止触发保护
    IF (rSocPct <= DL_SOC_LO) OR (rSocPct >= DL_SOC_HI) THEN
        IF rCRate * DL_SOC_DERATE < rCRate THEN
            rCRate := rCRate * DL_SOC_DERATE;
            nLimitBy := 2;
        END_IF;
    END_IF;

    rPowerKw := rCRate * rCapacityKwh;

    bOk := TRUE;
    FC_DL_BessCRateLimitCalc := bOk;
END_FUNCTION
