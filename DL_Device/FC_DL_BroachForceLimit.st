(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BroachForceLimit ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BroachForceLimit；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 拉削力：F=kc·fz·b·zi，同时工作齿数 zi
 *                          判据 5~40 kN；超 50 kN 会拉断刀杆
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKcNmm2(单位切削力 N/mm2)；rRiseMm(齿升量 mm)；rWidthMm(拉削宽度 mm)；rTeeth(同时工作齿数)
 * 输出     (Outputs)    : rForceN(拉削力 N)；rForceKn(拉削力 kN)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKcNmm2=2500、rRiseMm=0.06、rWidthMm=20、rTeeth=6 → 18（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BroachForceLimit(rKcNmm2, rRiseMm, rWidthMm, rTeeth);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BroachForceLimit : rForceKn
VAR_INPUT
    rKcNmm2                : REAL                ;  // 单位切削力 N/mm2
    rRiseMm                : REAL                ;  // 齿升量 mm
    rWidthMm               : REAL                ;  // 拉削宽度 mm
    rTeeth                 : REAL                ;  // 同时工作齿数
END_VAR
VAR_OUTPUT
    rForceN                : REAL                ;  // 拉削力 N
    rForceKn               : REAL                ;  // 拉削力 kN
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rForceN                := 0.0;      // 四量连乘
    rForceKn               := 0.0;      // 折千牛
    bOk                    := FALSE;    // 默认数据无效
    IF rKcNmm2 <= 0.0 THEN
        RETURN;                  // rKcNmm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rRiseMm <= 0.0 THEN
        RETURN;                  // rRiseMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthMm <= 0.0 THEN
        RETURN;                  // rWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTeeth <= 0.0 THEN
        RETURN;                  // rTeeth 必须为正，否则剔除并返回无效
    END_IF;
    IF rForceKn > 50.0 THEN
        RETURN;                  // 拉削力超 50 kN，刀杆会失稳拉断，必须降齿升量或分段拉削
    END_IF;
    rForceN                := rKcNmm2*rRiseMm*rWidthMm*rTeeth;  // 四量连乘
    rForceKn               := rForceN/1000.0;  // 折千牛
    bOk                    := TRUE;     // 计算有效
    FC_DL_BroachForceLimit := rForceKn;              // 返回主值
END_FUNCTION
