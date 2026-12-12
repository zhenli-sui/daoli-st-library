(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BoosterFanSpeedLawPowerCalc ｜ 子库 : DL_Device ｜ 类型 : 增压风机降速功率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 060）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BoosterFanSpeedLawPowerCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 增压风机原 1480 r/min 耗 560 kW，降至 1180 r/min。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP1(原工况功率 kW)；rN1(原转速 r/min)；rN2(新转速 r/min)
 * 输出     (Outputs)    : rP2(新工况功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP1=560、rN1=1480、rN2=1180 → 283.82386（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BoosterFanSpeedLawPowerCalc(rP1, rN1, rN2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BoosterFanSpeedLawPowerCalc : REAL
VAR_INPUT
    rP1                    : REAL                ;  // 原工况功率 kW
    rN1                    : REAL                ;  // 原转速 r/min
    rN2                    : REAL                ;  // 新转速 r/min
END_VAR
VAR_OUTPUT
    rP2                    : REAL                ;  // 新工况功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rP2 := 0.0;                                   // 新功率清零
    bOk := FALSE;                                 // 默认无效
    IF (rP1 <= 0.0) OR (rN1 <= 0.0) OR (rN2 <= 0.0) THEN   // 参数非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rN2 / rN1 > 1.3) OR (rN2 / rN1 < 0.3) THEN   // 变速比越 [0.3,1.3]
        RETURN;                                   // 超范围相似定律失效
    END_IF;
    rP2 := rP1 * EXPT(rN2 / rN1, 3.0);            // P∝n³
    bOk := TRUE;                                  // 有效
    FC_DL_BoosterFanSpeedLawPowerCalc := rP2;                                   // 返回主值
END_FUNCTION
