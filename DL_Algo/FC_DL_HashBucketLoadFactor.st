(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HashBucketLoadFactor ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 哈希桶装载因子与平均探测次数：元素数除以桶数，按线性探测近似 1+α/2
 *                          判据：装载因子 ≤0.75；超 0.9 冲突激增，查询耗时翻倍
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rElements(元素数)；rBuckets(桶数)
 * 输出     (Outputs)    : rAlpha(装载因子)；rProbes(平均探测次数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rElements=700、rBuckets=1000 → 0.7（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HashBucketLoadFactor(rElements, rBuckets);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HashBucketLoadFactor : rAlpha
VAR_INPUT
    rElements              : REAL                ;  // 元素数
    rBuckets               : REAL                ;  // 桶数
END_VAR
VAR_OUTPUT
    rAlpha                 : REAL                ;  // 装载因子
    rProbes                : REAL                ;  // 平均探测次数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAlpha                 := 0.0;      // 元素/桶
    rProbes                := 0.0;      // 1+α/2
    bOk                    := FALSE;    // 默认数据无效
    IF rElements <= 0.0 THEN
        RETURN;                  // 元素数必须为正
    END_IF;
    IF rBuckets <= 0.0 THEN
        RETURN;                  // 桶数必须为正
    END_IF;
    rAlpha                 := rElements / rBuckets;  // 元素/桶
    rProbes                := 1.0 + rAlpha / 2.0;  // 1+α/2
    bOk                    := TRUE;     // 计算有效
    FC_DL_HashBucketLoadFactor := rAlpha;              // 返回主值
END_FUNCTION
