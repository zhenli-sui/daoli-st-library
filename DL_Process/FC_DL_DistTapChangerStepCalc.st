(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistTapChangerStepCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电与变电所（有载调压）
 * 功能 (Function)       :
 *   有载调压分接头步进决策：由二次母线电压偏差算出「该往哪个方向动、动几档」，
 *   一次调用最多只放一档（防止一次电压跳变导致连动过冲），并给出死区与档位到头的判据。
 *   档位约定：档位号增大 = 二次电压升高（正调压）；现场接线相反时把 rStepPct 取负即可。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60214-1:2014（有载分接开关：
 *                         级电压、操作次数与调压范围）、GB/T 6451 油浸式电力变压器技术参数
 *                         中「调压范围与级电压」、DL/T 572 电力变压器运行规程（电压允许偏差
 *                         ±7% 与调压策略）；公式按公开定义自实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL/INT 运算，
 *                         不依赖任何厂商调压库
 * 接口约定 (Contract)   : 输入电压用同一侧、同一电压等级的实际值（V 或 kV 均可，只要
 *                         与 rTargetV 同单位）；死区按「全带宽」给出，内部取半带宽判定；
 *                         返回值为建议档位号，调用方需自行加延时与操作次数限幅
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   dev   = (Vmeas - Vtarget)/Vtarget * 100        电压偏差 [%]
//   need  = -dev / step                            需要的档位增量（正 = 升档位）
//   判据：|dev| <= deadband/2 → 不动；否则按 need 取整后限幅到 ±1 档/次
//   chg   = (suggest - current) * step             本次操作后的预期电压变化 [%]
// 调用示例 / usage:
//   nTap := FC_DL_DistTapChangerStepCalc(rMeasuredV := 398.0, rTargetV := 400.0,
//             nCurrentTap := 9, nTapMin := 1, nTapMax := 17, rStepPct := 1.25,
//             rDeadbandPct := 2.0, nSuggestTap => nNew, nDirection => nDir,
//             rDeviationPct => rDev, bAtLimit => bLim, rEstChangePct => rChg);
// 扫描周期 / 1 s（调压控制器内部再叠加 30~60 s 操作延时与次数限幅）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DistTapChangerStepCalc : INT
VAR_INPUT
    rMeasuredV   : REAL;  // 二次侧实测电压 / measured secondary voltage
    rTargetV     : REAL;  // 目标电压（同单位） / target voltage
    nCurrentTap  : INT;   // 当前档位号 / current tap position
    nTapMin      : INT;   // 最小档位 / min tap
    nTapMax      : INT;   // 最大档位 / max tap
    rStepPct     : REAL;  // 级电压 [%]，接反时取负 / step voltage in percent
    rDeadbandPct : REAL;  // 调压死区全带宽 [%] / deadband full width
END_VAR
VAR_OUTPUT
    nSuggestTap   : INT;   // 建议档位（未越限时 = 当前档 + 1 档以内）
    nDirection    : INT;   // -1 降档 ｜ 0 不动 ｜ +1 升档
    rDeviationPct : REAL;  // 电压偏差 [%]
    bAtLimit      : BOOL;  // TRUE = 已到档位尽头仍需调压（需上级手段）
    rEstChangePct : REAL;  // 本次动作预期电压变化 [%]
END_VAR
VAR CONSTANT
    DL_100 : REAL := 100.0;
    DL_HALF : REAL := 0.5;
END_VAR
VAR
    rDev    : REAL;
    rNeed   : REAL;
    nStep   : INT;
    nNew    : INT;
    rStepAb : REAL;
END_VAR

// 段 1｜预置
nSuggestTap := nCurrentTap;
nDirection := 0;
rDeviationPct := 0.0;
bAtLimit := FALSE;
rEstChangePct := 0.0;
nStep := 0;
nNew := nCurrentTap;
rStepAb := ABS(rStepPct);

// 段 2｜偏差与死区（目标电压非正、级电压为零时一律不动，避免除零放大）
IF (rTargetV > 0.0) AND (rStepAb > 0.0001) THEN
    rDev := (rMeasuredV - rTargetV) / rTargetV * DL_100;
    rDeviationPct := rDev;

    IF ABS(rDev) <= (rDeadbandPct * DL_HALF) THEN
        nStep := 0;
    ELSE
        // 档位升 → 电压升：正偏差需要降档位
        rNeed := -rDev / rStepPct;
        IF rNeed >= 1.0 THEN
            nStep := 1;
        ELSIF rNeed <= -1.0 THEN
            nStep := -1;
        ELSE
            nStep := 0;
        END_IF;
    END_IF;

    // 段 3｜档位限幅与到顶判定（到顶仍需调压 → bAtLimit，交上级手段处理）
    nNew := nCurrentTap + nStep;
    IF nNew > nTapMax THEN
        nNew := nTapMax;
        IF nStep > 0 THEN
            bAtLimit := TRUE;
        END_IF;
    ELSIF nNew < nTapMin THEN
        nNew := nTapMin;
        IF nStep < 0 THEN
            bAtLimit := TRUE;
        END_IF;
    END_IF;
    nSuggestTap := nNew;
    nDirection := nNew - nCurrentTap;
    rEstChangePct := INT_TO_REAL(nDirection) * rStepPct;
END_IF;

FC_DL_DistTapChangerStepCalc := nSuggestTap;
END_FUNCTION
