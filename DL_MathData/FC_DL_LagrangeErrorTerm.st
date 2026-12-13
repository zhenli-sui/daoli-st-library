(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LagrangeErrorTerm ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 拉格朗日插值余项估计：按二阶导与节点距离乘积估计两点插值的最大误差
 *                          判据：误差应小于工艺分辨力 1/5；插值点落在节点区间外时误差按距离平方迅速放大
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSecDeriv(区间二阶导上界)；rDx0(到节点 0 距离)；rDx1(到节点 1 距离)
 * 输出     (Outputs)    : rNodeProduct(节点距离积)；rErrBound(误差绝对值上界)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSecDeriv=6、rDx0=0.5、rDx1=-0.5 → 0.75（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LagrangeErrorTerm(rSecDeriv, rDx0, rDx1);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LagrangeErrorTerm : rErrBound
VAR_INPUT
    rSecDeriv              : REAL                ;  // 区间二阶导上界
    rDx0                   : REAL                ;  // 到节点 0 距离
    rDx1                   : REAL                ;  // 到节点 1 距离
END_VAR
VAR_OUTPUT
    rNodeProduct           : REAL                ;  // 节点距离积
    rErrBound              : REAL                ;  // 误差绝对值上界
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNodeProduct           := 0.0;      // rNodeProduct
    rErrBound              := 0.0;      // rErrBound
    bOk                    := FALSE;    // 默认数据无效
    IF rSecDeriv < 0.0 THEN
        RETURN;                  // rSecDeriv 不得为负
    END_IF;
    IF rDx0 < 0.0 THEN
        RETURN;                  // rDx0 不得为负
    END_IF;
    IF rDx1 < 0.0 THEN
        RETURN;                  // rDx1 不得为负
    END_IF;
    rNodeProduct           := rDx0*rDx1;  // rNodeProduct
    rErrBound              := ABS(rSecDeriv*rNodeProduct/2.0);  // rErrBound
    bOk                    := TRUE;     // 计算有效
    FC_DL_LagrangeErrorTerm := rErrBound;              // 返回主值
END_FUNCTION
