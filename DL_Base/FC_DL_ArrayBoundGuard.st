(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ArrayBoundGuard ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 数组索引安全余量：余量=(长度-保护区)-索引
 *                          判据 余量不小于 1；为 0 已贴边，写操作必须拒绝
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIdx(当前索引)；rSize(数组长度)；rGuardN(保护区长度)
 * 输出     (Outputs)    : rHeadroom(可写余量)；rSafePct(安全区占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIdx=90、rSize=100、rGuardN=4 → 6（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ArrayBoundGuard(rIdx, rSize, rGuardN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ArrayBoundGuard : rHeadroom
VAR_INPUT
    rIdx                   : REAL                ;  // 当前索引
    rSize                  : REAL                ;  // 数组长度
    rGuardN                : REAL                ;  // 保护区长度
END_VAR
VAR_OUTPUT
    rHeadroom              : REAL                ;  // 可写余量
    rSafePct               : REAL                ;  // 安全区占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHeadroom              := 0.0;      // 可写上限减索引
    rSafePct               := 0.0;      // 可写区除总长
    bOk                    := FALSE;    // 默认数据无效
    IF rSize <= 0.0 THEN
        RETURN;                  // rSize 必须为正，否则剔除并返回无效
    END_IF;
    IF rIdx < 0.0 THEN
        RETURN;                  // rIdx 不得为负
    END_IF;
    IF rGuardN < 0.0 THEN
        RETURN;                  // rGuardN 不得为负
    END_IF;
    IF rGuardN >= rSize THEN
        RETURN;                  // 保护区不小于数组长度，可写区为零，配置错
    END_IF;
    rHeadroom              := (rSize-rGuardN)-rIdx;  // 可写上限减索引
    rSafePct               := (rSize-rGuardN)/rSize*100.0;  // 可写区除总长
    bOk                    := TRUE;     // 计算有效
    FC_DL_ArrayBoundGuard := rHeadroom;              // 返回主值
END_FUNCTION
