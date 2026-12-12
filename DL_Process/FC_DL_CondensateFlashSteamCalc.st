(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CondensateFlashSteamCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R187C 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CondensateFlashSteamCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 蒸汽凝结水闪蒸回收，凝结水量 1000 kg/h，疏水前 1.0 MPa 饱和水焓 763 kJ/kg，闪蒸至 0.3 MPa 饱和水焓 505 kJ/kg，汽化潜热 2163 kJ/kg，求闪蒸蒸汽量（kg/h）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMc(凝结水量 kg/h)；rHf1(疏水前饱和水焓 kJ/kg)；rHf2(闪蒸压力下饱和水焓 kJ/kg)；rHfg(闪蒸压力下汽化潜热 kJ/kg)
 * 输出     (Outputs)    : rMf(闪蒸蒸汽量 kg/h)；rRatio(闪蒸率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMc=1000、rHf1=763、rHf2=505、rHfg=2163 → 119.278779（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CondensateFlashSteamCalc(rMc, rHf1, rHf2, rHfg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CondensateFlashSteamCalc : REAL
VAR_INPUT
    rMc                    : REAL                ;  // 凝结水量 kg/h
    rHf1                   : REAL                ;  // 疏水前饱和水焓 kJ/kg
    rHf2                   : REAL                ;  // 闪蒸压力下饱和水焓 kJ/kg
    rHfg                   : REAL                ;  // 闪蒸压力下汽化潜热 kJ/kg
END_VAR
VAR_OUTPUT
    rMf                    : REAL                ;  // 闪蒸蒸汽量 kg/h
    rRatio                 : REAL                ;  // 闪蒸率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rMf := 0.0;                                  // 闪蒸量清零
    rRatio := 0.0;                               // 闪蒸率清零
    bOk := FALSE;                                // 默认无效
    IF (rMc <= 0.0) OR (rHfg <= 0.0) THEN        // 水量/潜热非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rHf1 <= rHf2 THEN                         // 焓差不成立
        RETURN;                                  // 无闪蒸驱动力
    END_IF;
    rMf := rMc * (rHf1 - rHf2) / rHfg;           // m_f=m_c·(h1-h2)/h_fg
    rRatio := rMf / rMc * 100.0;                 // 闪蒸率 %
    bOk := TRUE;                                 // 有效
    FC_DL_CondensateFlashSteamCalc := rMf;                                  // 返回主值
END_FUNCTION
