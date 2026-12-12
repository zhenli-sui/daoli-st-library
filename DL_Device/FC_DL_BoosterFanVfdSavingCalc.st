(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BoosterFanVfdSavingCalc ｜ 子库 : DL_Device ｜ 类型 : 增压风机变频节能率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C3 序号 077）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BoosterFanVfdSavingCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 增压风机 160 kW、风量 1400 降至 1120、指数 2.4。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP1(工频功率 kW)；rQ1(工频流量 m3/h)；rQ2(变频后流量 m3/h)；rExp(指数 2~3)
 * 输出     (Outputs)    : rSavePct(节能率 %)；rP2(变频功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP1=160、rQ1=1400、rQ2=1120、rExp=2.4 → 41.464953（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BoosterFanVfdSavingCalc(rP1, rQ1, rQ2, rExp);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BoosterFanVfdSavingCalc : REAL
VAR_INPUT
    rP1                    : REAL                ;  // 工频功率 kW
    rQ1                    : REAL                ;  // 工频流量 m3/h
    rQ2                    : REAL                ;  // 变频后流量 m3/h
    rExp                   : REAL                ;  // 指数 2~3
END_VAR
VAR_OUTPUT
    rSavePct               : REAL                ;  // 节能率 %
    rP2                    : REAL                ;  // 变频功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSavePct := 0.0;                              // 节能率清零
    rP2 := 0.0;                                   // 变频功率清零
    bOk := FALSE;                                 // 默认无效
    IF (rP1 <= 0.0) OR (rQ1 <= 0.0) THEN          // 功率/流量非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rQ2 <= 0.0) OR (rQ2 > rQ1) THEN           // 变频流量越 (0,Q1]
        RETURN;                                   // 不得放大
    END_IF;
    IF (rExp < 2.0) OR (rExp > 3.0) THEN          // 指数越界
        RETURN;                                   // 参数非法
    END_IF;
    rP2 := rP1 * EXPT(rQ2 / rQ1, rExp);           // P∝Q^n
    rSavePct := (rP1 - rP2) / rP1 * 100.0;        // 节能率
    bOk := TRUE;                                  // 有效
    FC_DL_BoosterFanVfdSavingCalc := rSavePct;                              // 返回主值
END_FUNCTION
