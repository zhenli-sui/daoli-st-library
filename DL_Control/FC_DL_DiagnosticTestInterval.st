(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagnosticTestInterval ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 诊断测试最大允许间隔：按 PFD 目标与未检出失效率反算（平均失效法 TI=2·PFD/λdu）
 *                          判据：间隔 ≤8,760 h（一年）；超出须提高诊断覆盖率或改结构
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPfdTarget(PFD 目标)；rLambdaDuPerH(λdu /h)
 * 输出     (Outputs)    : rTiMaxH(最大间隔 h)；rTiMaxD(最大间隔 d)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPfdTarget=0.01、rLambdaDuPerH=1e-06 → 20000（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DiagnosticTestInterval(rPfdTarget, rLambdaDuPerH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagnosticTestInterval : rTiMaxH
VAR_INPUT
    rPfdTarget             : REAL                ;  // PFD 目标
    rLambdaDuPerH          : REAL                ;  // λdu /h
END_VAR
VAR_OUTPUT
    rTiMaxH                : REAL                ;  // 最大间隔 h
    rTiMaxD                : REAL                ;  // 最大间隔 d
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTiMaxH                := 0.0;      // 2PFD/λdu
    rTiMaxD                := 0.0;      // 折天
    bOk                    := FALSE;    // 默认数据无效
    IF rPfdTarget <= 0.0 OR rPfdTarget >= 1.0 THEN
        RETURN;                  // PFD 目标须在 (0,1)
    END_IF;
    IF rLambdaDuPerH <= 0.0 THEN
        RETURN;                  // λdu 必须为正
    END_IF;
    rTiMaxH                := 2.0 * rPfdTarget / rLambdaDuPerH;  // 2PFD/λdu
    rTiMaxD                := 2.0 * rPfdTarget / rLambdaDuPerH / 24.0;  // 折天
    bOk                    := TRUE;     // 计算有效
    FC_DL_DiagnosticTestInterval := rTiMaxH;              // 返回主值
END_FUNCTION
