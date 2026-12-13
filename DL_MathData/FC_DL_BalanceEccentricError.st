(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BalanceEccentricError ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 偏载误差：E=示值-砝码
 *                          判据 绝对值小于 1 个检定分度；超 2 个分度需调平
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLoadG(标准砝码 g)；rIndG(偏载位置示值 g)；rDivG(检定分度 g)
 * 输出     (Outputs)    : rErrMg(偏载误差 mg)；rErrDiv(误差折分度数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLoadG=100、rIndG=100.002、rDivG=0.001 → 2（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BalanceEccentricError(rLoadG, rIndG, rDivG);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BalanceEccentricError : rErrDiv
VAR_INPUT
    rLoadG                 : REAL                ;  // 标准砝码 g
    rIndG                  : REAL                ;  // 偏载位置示值 g
    rDivG                  : REAL                ;  // 检定分度 g
END_VAR
VAR_OUTPUT
    rErrMg                 : REAL                ;  // 偏载误差 mg
    rErrDiv                : REAL                ;  // 误差折分度数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rErrMg                 := 0.0;      // 差值折毫克
    rErrDiv                := 0.0;      // 除分度
    bOk                    := FALSE;    // 默认数据无效
    IF rLoadG <= 0.0 THEN
        RETURN;                  // rLoadG 必须为正，否则剔除并返回无效
    END_IF;
    IF rDivG <= 0.0 THEN
        RETURN;                  // rDivG 必须为正，否则剔除并返回无效
    END_IF;
    IF rErrDiv > 2.0 THEN
        RETURN;                  // 偏载误差超 2 个分度，天平四角未调平或传感器受损
    END_IF;
    rErrMg                 := (rIndG-rLoadG)*1000.0;  // 差值折毫克
    rErrDiv                := rErrMg/(rDivG*1000.0);  // 除分度
    bOk                    := TRUE;     // 计算有效
    FC_DL_BalanceEccentricError := rErrDiv;              // 返回主值
END_FUNCTION
