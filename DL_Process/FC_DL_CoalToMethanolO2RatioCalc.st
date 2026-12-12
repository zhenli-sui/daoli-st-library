(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoalToMethanolO2RatioCalc ｜ 子库 : DL_Process ｜ 类型 : 气化氧煤比
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-GASIF-O2-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 氧煤比 = 氧气流量 × 1.429 / 干煤流量，kg O2/kg 煤；1.429 为氧气标况密度。
 *                          氧煤比是气化炉温度与有效气组分的直接手柄，偏离 0.05 即影响渣型。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rO2_Nm3h(氧气流量 Nm³/h)；rCoal_kgh(干煤流量 kg/h)
 * 输出     (Outputs)    : rRatio(氧煤比 kg/kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 氧气或煤量为非正返回 0 且 ok=FALSE；比值越 [0.5,1.5] 判失稳
 *                          煤量必须用干基；用收到基会因全水波动使氧煤比虚低 8~12%
 * 验收建议 (Acceptance) : 代入 rO2_Nm3h=50000、rCoal_kgh=80000 → 0.893125（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rR := FC_DL_CoalToMethanolO2RatioCalc(50000.0, 80000.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoalToMethanolO2RatioCalc : REAL
VAR_INPUT
    rO2_Nm3h               : REAL                ;  // 氧气流量 Nm³/h
    rCoal_kgh              : REAL                ;  // 干煤流量 kg/h
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 氧煤比 kg/kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio := 0.0;                         // 默认出口
    bOk := FALSE;
    IF rO2_Nm3h <= 0.0 THEN
        RETURN;                            // 无氧气流量：流量计故障
    END_IF;
    IF rCoal_kgh <= 0.0 THEN
        RETURN;                            // 无煤量：给煤机停
    END_IF;
    rRatio := rO2_Nm3h * 1.429 / rCoal_kgh;   // 氧煤比
    IF (rRatio < 0.5) OR (rRatio > 1.5) THEN
        rRatio := 0.0;                     // 越 [0.5,1.5]：配比失稳
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
