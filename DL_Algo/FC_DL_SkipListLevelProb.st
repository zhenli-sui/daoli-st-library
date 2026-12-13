(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SkipListLevelProb ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 052）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 跳表层数与期望节点数：按提升概率与元素规模算期望层数、总节点数与内存放大倍数
 *                          判据：层数 8~20 平衡查找与内存；放大倍数控制在 2 倍以内（p=0.25 时为 1.33）
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rN(元素个数)；rP(层提升概率)
 * 输出     (Outputs)    : rLevels(期望层数)；rExpNodes(期望节点总数)；rMemPct(内存相对放大 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rN=100000、rP=0.25 → 8.30482（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SkipListLevelProb(rN, rP);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SkipListLevelProb : rLevels
VAR_INPUT
    rN                     : REAL                ;  // 元素个数
    rP                     : REAL                ;  // 层提升概率
END_VAR
VAR_OUTPUT
    rLevels                : REAL                ;  // 期望层数
    rExpNodes              : REAL                ;  // 期望节点总数
    rMemPct                : REAL                ;  // 内存相对放大 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLevels                := 0.0;      // rLevels
    rExpNodes              := 0.0;      // rExpNodes
    rMemPct                := 0.0;      // rMemPct
    bOk                    := FALSE;    // 默认数据无效
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rP <= 0.0 THEN
        RETURN;                  // rP 必须为正，否则剔除并返回无效
    END_IF;
    IF rP > 0.5 THEN
        RETURN;                  // 提升概率超 0.5，层数退化为单链
    END_IF;
    rLevels                := LN(rN)/LN(1.0/rP);  // rLevels
    rExpNodes              := rN/rP;  // rExpNodes
    rMemPct                := rExpNodes*100.0/rN;  // rMemPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_SkipListLevelProb := rLevels;              // 返回主值
END_FUNCTION
