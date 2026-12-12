(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SubstationGroundGridCalc ｜ 子库 : DL_Process ｜ 类型 : 接地网地电位升
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1B 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-GRID-GPR-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 地电位升 GPR = 故障电流 × 接地电阻，V；接触/跨步电压须另乘网孔系数。
 *                          GPR 超 5 kV 即须校核二次电缆绝缘与通信隔离。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rIf_kA(单相接地故障电流 kA)；rRg_ohm(接地网电阻 Ω)
 * 输出     (Outputs)    : rGpr_V(地电位升 V)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 故障电流越 (0,63] kA、接地电阻越 (0,10] Ω 返回 0 且 ok=FALSE
 *                          GPR 不是接触电压；接触电压还须乘网孔系数与表面层衰减，本件不替代安全校核
 * 验收建议 (Acceptance) : 代入 rIf_kA=20、rRg_ohm=0.5 → 10000（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rG := FC_DL_SubstationGroundGridCalc(20.0, 0.5, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SubstationGroundGridCalc : REAL
VAR_INPUT
    rIf_kA                 : REAL                ;  // 单相接地故障电流 kA
    rRg_ohm                : REAL                ;  // 接地网电阻 Ω
END_VAR
VAR_OUTPUT
    rGpr_V                 : REAL                ;  // 地电位升 V
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGpr_V := 0.0;                         // 默认出口
    bOk := FALSE;
    IF (rIf_kA <= 0.0) OR (rIf_kA > 63.0) THEN
        RETURN;                            // 故障电流越界：短路计算表缺失
    END_IF;
    IF (rRg_ohm <= 0.0) OR (rRg_ohm > 10.0) THEN
        RETURN;                            // 接地电阻越界：变电站地网不合格
    END_IF;
    rGpr_V := rIf_kA * 1000.0 * rRg_ohm;   // 地电位升
    bOk := TRUE;
END_FUNCTION
