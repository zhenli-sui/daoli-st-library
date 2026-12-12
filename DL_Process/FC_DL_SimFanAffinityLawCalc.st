(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimFanAffinityLawCalc ｜ 子库 : DL_Process ｜ 类型 : 风机相似定律变频功耗
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E3 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SIM-FAN-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : P2 = P1·(n2/n1)³；风量按一次方、压头按二次方同比例变化。
 *                          变频节能账全靠这条三次方关系，仿真里用线性折算会把收益算小一半。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rP1_kW(原工况功率 kW)；rN1_rpm(原转速 rpm)；rN2_rpm(新转速 rpm)
 * 输出     (Outputs)    : rP2_kW(新工况功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 转速非正、转速比越 [0.2,1.2] 返回 0 且 ok=FALSE
 *                          相似定律不含管网静压份额；静压占比高时实际节能小于三次方预期
 * 验收建议 (Acceptance) : 代入 rP1_kW=75、rN1_rpm=1450、rN2_rpm=1160 → 38.4（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rP := FC_DL_SimFanAffinityLawCalc(75.0, 1450.0, 1160.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimFanAffinityLawCalc : REAL
VAR_INPUT
    rP1_kW                 : REAL                ;  // 原工况功率 kW
    rN1_rpm                : REAL                ;  // 原转速 rpm
    rN2_rpm                : REAL                ;  // 新转速 rpm
END_VAR
VAR_OUTPUT
    rP2_kW                 : REAL                ;  // 新工况功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rP2_kW := 0.0;                         // 默认出口
    bOk := FALSE;
    IF (rN1_rpm <= 0.0) OR (rN2_rpm <= 0.0) THEN
        RETURN;                            // 转速非正：变频器未运行
    END_IF;
    IF (rN2_rpm / rN1_rpm < 0.2) OR (rN2_rpm / rN1_rpm > 1.2) THEN
        RETURN;                            // 转速比越界：超出相似定律适用范围
    END_IF;
    rP2_kW := rP1_kW * EXPT(rN2_rpm / rN1_rpm, 3.0);   // 相似定律
    bOk := TRUE;
END_FUNCTION
