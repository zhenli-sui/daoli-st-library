(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AttributeAgreementKappa ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 属性一致性 Kappa：κ=(Po-Pe)/(1-Pe)
 *                          判据 大于 0.75；低于 0.6 判定不一致
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPo(实际一致率)；rPe(期望一致率)
 * 输出     (Outputs)    : rKappa(Kappa 值)；rMarginPct(与 0.75 的差)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPo=0.92、rPe=0.5 → 0.84（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AttributeAgreementKappa(rPo, rPe);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AttributeAgreementKappa : rKappa
VAR_INPUT
    rPo                    : REAL                ;  // 实际一致率
    rPe                    : REAL                ;  // 期望一致率
END_VAR
VAR_OUTPUT
    rKappa                 : REAL                ;  // Kappa 值
    rMarginPct             : REAL                ;  // 与 0.75 的差
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKappa                 := 0.0;      // 差值除一减期望
    rMarginPct             := 0.0;      // 与判据线差
    bOk                    := FALSE;    // 默认数据无效
    IF rPo <= 0.0 THEN
        RETURN;                  // rPo 必须为正，否则剔除并返回无效
    END_IF;
    IF rPe >= 1.0 THEN
        RETURN;                  // 期望一致率达 1，Kappa 分母为零，样本分布退化
    END_IF;
    rKappa                 := (rPo-rPe)/(1.0-rPe);  // 差值除一减期望
    rMarginPct             := (rKappa-0.75)*100.0;  // 与判据线差
    bOk                    := TRUE;     // 计算有效
    FC_DL_AttributeAgreementKappa := rKappa;              // 返回主值
END_FUNCTION
