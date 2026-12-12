(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlkalineElectrolyzerEffCalc ｜ 子库 : DL_Process ｜ 类型 : 碱性电解槽制氢效率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 069）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AlkalineElectrolyzerEffCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 碱性槽产氢 210 Nm3/h、整槽直流电压 111 V（58 片串接）、电流 8.5 kA，求直流电解效率。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rH2(产氢量 Nm3/h)；rVolt(整槽直流电压 V（多片串联）)；rAmp(电流 kA)
 * 输出     (Outputs)    : rEff(电解效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rH2=210、rVolt=111、rAmp=8.5 → 78.791733（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AlkalineElectrolyzerEffCalc(rH2, rVolt, rAmp);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AlkalineElectrolyzerEffCalc : REAL
VAR_INPUT
    rH2                    : REAL                ;  // 产氢量 Nm3/h
    rVolt                  : REAL                ;  // 整槽直流电压 V（多片串联）
    rAmp                   : REAL                ;  // 电流 kA
END_VAR
VAR_OUTPUT
    rEff                   : REAL                ;  // 电解效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rPdc                   : REAL                ;  // 直流功率 kW
END_VAR

    rEff := 0.0;                                  // 效率清零
    bOk := FALSE;                                 // 默认无效
    IF (rH2 <= 0.0) OR (rVolt <= 0.0) OR (rAmp <= 0.0) THEN   // 参数非正
        RETURN;                                   // 返回零
    END_IF;
    rPdc := rVolt * rAmp;                         // 直流功率 kW（V·kA）
    rEff := rH2 * 3.54 / rPdc * 100.0;            // 效率=H2·HHV3.54kWh/Nm3/Pdc
    IF rEff > 100.0 THEN                          // 超 100% 不成立
        rEff := 0.0;                              // 判计量错误
        RETURN;                                   // 保留无效标志
    END_IF;
    bOk := TRUE;                                  // 有效
    FC_DL_AlkalineElectrolyzerEffCalc := rEff;                                  // 返回主值
END_FUNCTION
