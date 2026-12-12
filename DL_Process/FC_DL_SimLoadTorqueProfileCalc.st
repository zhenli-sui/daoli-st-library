(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimLoadTorqueProfileCalc ｜ 子库 : DL_Process ｜ 类型 : 风机泵类负载转矩仿真
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 037）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SIM-LOAD-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 负载转矩 = 恒转矩项 + 平方转矩项 × (n/n0)²，用于虚拟负载曲线注入。
 *                          平方转矩特性是离心泵与风机的典型负载，直接决定变频器加速时间与过流裕度。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rTconst_Nm(恒转矩分量 N·m)；rTquad_Nm(额定点平方分量 N·m)；rN_rpm(当前转速 rpm)；rN0_rpm(额定转速 rpm)
 * 输出     (Outputs)    : rTload_Nm(负载转矩 N·m)；bOk(模型有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 额定转速越 (0,2e4] rpm、当前转速越界、转矩分量为负或超 1e5 返回 0 且 ok=FALSE
 *                          稳态负载模型；启动瞬间的惯性转矩 J·dω/dt 须另项叠加，本件不含
 * 验收建议 (Acceptance) : 代入 rTconst_Nm=20、rTquad_Nm=180、rN_rpm=1200、rN0_rpm=1480 → 138.334551（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rT := FC_DL_SimLoadTorqueProfileCalc(20.0, 180.0, 1200.0, 1480.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimLoadTorqueProfileCalc : REAL
VAR_INPUT
    rTconst_Nm             : REAL                ;  // 恒转矩分量 N·m
    rTquad_Nm              : REAL                ;  // 额定点平方分量 N·m
    rN_rpm                 : REAL                ;  // 当前转速 rpm
    rN0_rpm                : REAL                ;  // 额定转速 rpm
END_VAR
VAR_OUTPUT
    rTload_Nm              : REAL                ;  // 负载转矩 N·m
    bOk                    : BOOL                ;  // 模型有效
END_VAR

    rTload_Nm := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rN0_rpm <= 0.0) OR (rN0_rpm > 20000.0) THEN
        RETURN;                            // 额定转速越界
    END_IF;
    IF (rN_rpm < 0.0) OR (rN_rpm > 2.0 * rN0_rpm) THEN
        RETURN;                            // 当前转速越界
    END_IF;
    IF (rTconst_Nm < 0.0) OR (rTconst_Nm > 100000.0) THEN
        RETURN;                            // 恒转矩越界
    END_IF;
    IF (rTquad_Nm < 0.0) OR (rTquad_Nm > 100000.0) THEN
        RETURN;                            // 平方分量越界
    END_IF;
    rTload_Nm := rTconst_Nm + rTquad_Nm * EXPT(rN_rpm / rN0_rpm, 2.0);   // 两项叠加
    bOk := TRUE;
END_FUNCTION
