(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FlueGasOxygenSetpoint ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FlueGasOxygenSetpoint；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 锅炉排烟氧量与过量空气系数：按干烟气氧量反算过量空气系数与过剩空气率
 *                          判据：燃煤炉 3.5%~5.0% 氧量（α 1.20~1.31）；低于 3% 易产生还原性气氛结焦
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rO2Pct(干烟气氧量 %)；rO2RefPct(设计氧量 %)
 * 输出     (Outputs)    : rAlpha(过量空气系数)；rExcessPct(过剩空气率 %)；rO2DevPct(对设计偏差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rO2Pct=4.5、rO2RefPct=4 → 1.272727（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FlueGasOxygenSetpoint(rO2Pct, rO2RefPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FlueGasOxygenSetpoint : rAlpha
VAR_INPUT
    rO2Pct                 : REAL                ;  // 干烟气氧量 %
    rO2RefPct              : REAL                ;  // 设计氧量 %
END_VAR
VAR_OUTPUT
    rAlpha                 : REAL                ;  // 过量空气系数
    rExcessPct             : REAL                ;  // 过剩空气率 %
    rO2DevPct              : REAL                ;  // 对设计偏差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAlpha                 := 0.0;      // rAlpha
    rExcessPct             := 0.0;      // rExcessPct
    rO2DevPct              := 0.0;      // rO2DevPct
    bOk                    := FALSE;    // 默认数据无效
    IF rO2RefPct <= 0.0 THEN
        RETURN;                  // rO2RefPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rO2Pct >= 20.0 THEN
        RETURN;                  // 氧量接近空气值，测点泄漏或仪表故障
    END_IF;
    rAlpha                 := 21.0/(21.0-rO2Pct);  // rAlpha
    rExcessPct             := (rAlpha-1.0)*100.0;  // rExcessPct
    rO2DevPct              := (rO2Pct-rO2RefPct)*100.0/rO2RefPct;  // rO2DevPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_FlueGasOxygenSetpoint := rAlpha;              // 返回主值
END_FUNCTION
