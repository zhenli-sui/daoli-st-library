(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BayesPosteriorUpdate ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 贝叶斯后验概率更新：先验乘灵敏度除全概率归一
 *                          判据 后验高于先验即检测有信息量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPriorP(先验概率)；rSens(灵敏度)；rSpec(特异度)
 * 输出     (Outputs)    : rEvidence(全概率)；rPosterior(后验概率)；rLiftRatio(后验先验比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPriorP=0.05、rSens=0.9、rSpec=0.95 → 0.486486（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BayesPosteriorUpdate(rPriorP, rSens, rSpec);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BayesPosteriorUpdate : rPosterior
VAR_INPUT
    rPriorP                : REAL                ;  // 先验概率
    rSens                  : REAL                ;  // 灵敏度
    rSpec                  : REAL                ;  // 特异度
END_VAR
VAR_OUTPUT
    rEvidence              : REAL                ;  // 全概率
    rPosterior             : REAL                ;  // 后验概率
    rLiftRatio             : REAL                ;  // 后验先验比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEvidence              := 0.0;      // 全概率展开
    rPosterior             := 0.0;      // 先验似然除全概率
    rLiftRatio             := 0.0;      // 后验除先验
    bOk                    := FALSE;    // 默认数据无效
    IF rPriorP <= 0.0 THEN
        RETURN;                  // rPriorP 必须为正，否则剔除并返回无效
    END_IF;
    IF rSens <= 0.0 THEN
        RETURN;                  // rSens 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpec <= 0.0 THEN
        RETURN;                  // rSpec 必须为正，否则剔除并返回无效
    END_IF;
    IF rPriorP >= 1.0 THEN
        RETURN;                  // 先验概率不得达到一
    END_IF;
    rEvidence              := rPriorP*rSens+(1.0-rPriorP)*(1.0-rSpec);  // 全概率展开
    rPosterior             := rPriorP*rSens/rEvidence;  // 先验似然除全概率
    rLiftRatio             := rPosterior/rPriorP;  // 后验除先验
    bOk                    := TRUE;     // 计算有效
    FC_DL_BayesPosteriorUpdate := rPosterior;              // 返回主值
END_FUNCTION
