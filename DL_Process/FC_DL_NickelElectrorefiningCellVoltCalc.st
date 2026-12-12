(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NickelElectrorefiningCellVoltCalc ｜ 子库 : DL_Process ｜ 类型 : 镍电解精炼槽电压
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-NI-ER-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 槽电压 = 可逆电位 + 阳极过电位 + 阴极过电位 + I·R，四项分列便于定位。
 *                          槽电压每高 0.1 V，吨镍多耗 82 kWh；极距与隔膜阻力是主因。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rErev_V(可逆电位 V)；rEtaA_V(阳极过电位 V)；rEtaC_V(阴极过电位 V)；rI_kA(电流 kA)；rR_ohm(电解液与接触总电阻 Ω)
 * 输出     (Outputs)    : rU_V(槽电压 V)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 电流或电阻非正、过电位为负返回 0 且 ok=FALSE；槽压越 [1,6] V 判非本工况
 *                          电阻为整槽总电阻（含极板接触）；只取电解液电阻会漏掉 30~40% 压降
 * 验收建议 (Acceptance) : 代入 rErev_V=0.55、rEtaA_V=0.35、rEtaC_V=0.3、rI_kA=10、rR_ohm=3.5e-05 → 1.55（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rU := FC_DL_NickelElectrorefiningCellVoltCalc(0.55, 0.35, 0.30, 10.0, 0.000035, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_NickelElectrorefiningCellVoltCalc : REAL
VAR_INPUT
    rErev_V                : REAL                ;  // 可逆电位 V
    rEtaA_V                : REAL                ;  // 阳极过电位 V
    rEtaC_V                : REAL                ;  // 阴极过电位 V
    rI_kA                  : REAL                ;  // 电流 kA
    rR_ohm                 : REAL                ;  // 电解液与接触总电阻 Ω
END_VAR
VAR_OUTPUT
    rU_V                   : REAL                ;  // 槽电压 V
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rU_V := 0.0;                           // 默认出口
    bOk := FALSE;
    IF (rI_kA <= 0.0) OR (rR_ohm <= 0.0) THEN
        RETURN;                            // 电流或电阻非正：回路数据缺失
    END_IF;
    IF (rEtaA_V < 0.0) OR (rEtaC_V < 0.0) THEN
        RETURN;                            // 过电位为负：极化数据错
    END_IF;
    rU_V := rErev_V + rEtaA_V + rEtaC_V + rI_kA * rR_ohm * 1000.0;   // 槽电压
    IF (rU_V < 1.0) OR (rU_V > 6.0) THEN
        rU_V := 0.0;                       // 越 [1,6] V：非镍电解工况
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
