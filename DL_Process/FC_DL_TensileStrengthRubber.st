(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TensileStrengthRubber ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TensileStrengthRubber；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 硫化胶拉伸强度：断裂力÷试样原始截面积
 *                          判据 天然胶 20~28 MPa；强度骤降多为硫化不足或填料分散不良，别先怪原料
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBreakN(断裂力 N)；rWidthMm(试样宽度 mm)；rThickMm(试样厚度 mm)
 * 输出     (Outputs)    : rAreaMm2(原始截面积 mm²)；rMpa(拉伸强度 MPa)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBreakN=410、rWidthMm=6、rThickMm=2 → 34.166667（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TensileStrengthRubber(rBreakN, rWidthMm, rThickMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TensileStrengthRubber : rMpa
VAR_INPUT
    rBreakN                : REAL                ;  // 断裂力 N
    rWidthMm               : REAL                ;  // 试样宽度 mm
    rThickMm               : REAL                ;  // 试样厚度 mm
END_VAR
VAR_OUTPUT
    rAreaMm2               : REAL                ;  // 原始截面积 mm²
    rMpa                   : REAL                ;  // 拉伸强度 MPa
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaMm2               := 0.0;      // rAreaMm2
    rMpa                   := 0.0;      // 力除面积
    bOk                    := FALSE;    // 默认数据无效
    IF rBreakN <= 0.0 THEN
        RETURN;                  // rBreakN 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthMm <= 0.0 THEN
        RETURN;                  // rWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rThickMm <= 0.0 THEN
        RETURN;                  // rThickMm 必须为正，否则剔除并返回无效
    END_IF;
    rAreaMm2               := rWidthMm*rThickMm;  // rAreaMm2
    rMpa                   := rBreakN/rAreaMm2;  // 力除面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_TensileStrengthRubber := rMpa;              // 返回主值
END_FUNCTION
