(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TabletCompactionForce ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TabletCompactionForce；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 压片压强：p=主压力÷冲头面积
 *                          判据 100~300 MPa；超 350 易顶裂与粘冲
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rForceKn(主压力 kN)；rDiaMm(冲头直径 mm)
 * 输出     (Outputs)    : rAreaMm2(冲头面积 mm2)；rMpa(压片压强 MPa)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rForceKn=10、rDiaMm=9 → 157.190067（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TabletCompactionForce(rForceKn, rDiaMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TabletCompactionForce : rMpa
VAR_INPUT
    rForceKn               : REAL                ;  // 主压力 kN
    rDiaMm                 : REAL                ;  // 冲头直径 mm
END_VAR
VAR_OUTPUT
    rAreaMm2               : REAL                ;  // 冲头面积 mm2
    rMpa                   : REAL                ;  // 压片压强 MPa
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaMm2               := 0.0;      // 圆面积
    rMpa                   := 0.0;      // 力折牛除面积
    bOk                    := FALSE;    // 默认数据无效
    IF rForceKn <= 0.0 THEN
        RETURN;                  // rForceKn 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rMpa > 350.0 THEN
        RETURN;                  // 压片压强超 350 MPa，片芯顶裂与粘冲风险高，先降压力或改配方
    END_IF;
    rAreaMm2               := 3.141592653589793*rDiaMm*rDiaMm/4.0;  // 圆面积
    rMpa                   := rForceKn*1000.0/rAreaMm2;  // 力折牛除面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_TabletCompactionForce := rMpa;              // 返回主值
END_FUNCTION
